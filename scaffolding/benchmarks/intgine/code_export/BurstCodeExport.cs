#if UNITY_EDITOR
using System;
using System.Collections;
using System.IO;
using System.Linq;
using System.Reflection;
using Unity.Burst;
using UnityEditor.PackageManager;
using UnityEngine;

public static class BurstCodeExport
{
    private const BindingFlags Members = BindingFlags.Public | BindingFlags.NonPublic |
        BindingFlags.Static | BindingFlags.Instance;

    private static object Read(object entry, string name)
    {
        var type = entry.GetType();
        return type.GetField(name, Members)?.GetValue(entry) ??
            type.GetProperty(name, Members)?.GetValue(entry);
    }

    private static MethodInfo Method(Type type, string name) => type.GetMethod(name, Members)
        ?? throw new MissingMethodException(type.FullName, name);

    public static void Run()
    {
        var path = Environment.GetEnvironmentVariable("TOWER_BURST_EXPORT");
        var fixture = Environment.GetEnvironmentVariable("TOWER_BURST_FIXTURE");
        var (job, editor, version) = fixture switch
        {
            "ecs" => ("Advance", "6000.6.8f1", "2.0.0"),
            "codec" => ("PacketCodecCheck+CheckBatch", "6000.3.10f1", "1.8.25"),
            "spring-bounded" => ("BoundedSpringTick", "6000.6.8f1", "2.0.0"),
            "spring" => ("SpringTick", "6000.6.8f1", "2.0.0"),
            _ => throw new InvalidOperationException("Unknown fixture " + fixture)
        };
        if (!Directory.Exists(path) || Directory.GetFileSystemEntries(path).Length != 0)
            throw new InvalidOperationException("An empty export directory is required.");
        if (Application.unityVersion != editor ||
            PackageInfo.GetAllRegisteredPackages().Single(p => p.name == "com.unity.burst").version != version)
            throw new InvalidOperationException("Unexpected Editor or Burst version.");

        var builtin = version == "2.0.0";
        var inspectorAssembly = Assembly.Load(builtin ? "UnityEditor.BurstModule" : "Unity.Burst.Editor");
        var inspector = inspectorAssembly.GetType("Unity.Burst.Editor.BurstInspectorGUI", true);
        var reflection = (builtin ? inspectorAssembly : typeof(BurstCompiler).Assembly)
            .GetType("Unity.Burst.Editor.BurstReflection", true);
        if (fixture != "spring-bounded")
        {
            BurstCompiler.Options.EnableBurstCompilation = true;
            BurstCompiler.Options.EnableBurstSafetyChecks = true;
            BurstCompiler.Options.ForceEnableBurstSafetyChecks = true;
        }

        var find = Method(reflection, "FindExecuteMethods");
        object[] discoveryArguments = builtin ? null : new[]
        {
            reflection.GetField("EditorAssembliesThatCanPossiblyContainJobs", Members).GetValue(null),
            Enum.ToObject(find.GetParameters()[1].ParameterType, 0)
        };
        var targets = (IEnumerable)Read(find.Invoke(null, discoveryArguments), "CompileTargets");
        var entry = targets.Cast<object>().Single(target => builtin
            ? ((string)Read(target, "MethodName")).Contains("[[" + job + ",", StringComparison.Ordinal)
            : ((Type)Read(target, "JobType")).FullName == job);
        if ((bool)Read(entry, "IsStaticMethod") || (builtin && !(bool)Read(entry, "IsValidTarget")))
            throw new InvalidOperationException("Inspector selected an invalid job producer.");
        var selected = Read(entry, builtin ? "MethodName" : "Method");
        string flags;
        if (builtin)
            flags = (string)Read(entry, "DefaultOptions");
        else
        {
            object[] args = { Read(entry, "JobType"), null, false, true, false };
            if (!(bool)Method(typeof(BurstCompilerOptions), "TryGetOptions").Invoke(BurstCompiler.Options, args))
                throw new InvalidOperationException("Inspector found no job flags.");
            flags = (string)args[1];
        }
        var modes = (string[])Method(inspector, "GetDisasmOptions").Invoke(null, null);
        var disassemble = Method(inspector, "GetDisassembly");
        File.WriteAllLines(Path.Combine(path, "identity.txt"), new[]
        {
            $"Editor={editor}", $"Burst={version}", $"Job={job}", $"Producer={selected}",
            $"Inspector={inspectorAssembly.FullName}",
            $"SafetyEnabled={BurstCompiler.Options.EnableBurstSafetyChecks}",
            $"SafetyForced={BurstCompiler.Options.ForceEnableBurstSafetyChecks}",
            "Execution=Inspector export only"
        });
        var invalidOptions = flags.TrimEnd() + "\n--target=InvalidTowerExportControl" + modes[0];
        var invalidResult = (string)disassemble.Invoke(null, new[] { selected, invalidOptions });
        File.WriteAllText(Path.Combine(path, "control.txt"), invalidResult ?? "");
        var targetsToExport = new[] { "X86_SSE2", "X64_SSE2", "ARMV7A_NEON32", "ARMV8A_AARCH64" };
        foreach (var cpu in targetsToExport)
        foreach (var (mode, index) in new[] { ("asm", 0), ("raw", 2), ("opt", 3), ("passes", 4) })
        {
            var options = flags.TrimEnd() + "\n--target=" + cpu + "\n--debug=" +
                (mode == "passes" ? "1" : "0") + modes[index];
            var cell = Path.Combine(path, cpu + "." + mode);
            File.WriteAllText(cell + ".options", options);
            var result = (string)disassemble.Invoke(null, new[] { selected, options });
            File.WriteAllText(cell + ".txt", result ?? "");
        }
    }
}
#endif
