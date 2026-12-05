using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using Unity.Burst;
using Unity.Collections;
using Unity.Collections.LowLevel.Unsafe;
using Unity.Jobs;
using Unity.Jobs.LowLevel.Unsafe;
using Unity.Mathematics;
using B = PhysicsCheck.Body;

public static unsafe class SpringPoolCheck
{
    [StructLayout(LayoutKind.Sequential)]
    struct Interval { public long First, Count, Thread, Start, End; }

    [DllImport("spring_pair", EntryPoint="spring_pool_open")] static extern IntPtr Open(int width);
    [DllImport("spring_pair", EntryPoint="spring_pool_close")] static extern void Close(IntPtr pool);
    [DllImport("spring_pair", EntryPoint="spring_pool_step")]
    static extern int Step(IntPtr pool, B* current, int available, B* result, int capacity, int count);
    [DllImport("spring_pair", EntryPoint="spring_pool_trace")]
    static extern int Trace(IntPtr pool, B* current, int available, B* result, int capacity, int count, Interval* times, int slots);
    [DllImport("spring_static", EntryPoint="spring_pool_open")] static extern IntPtr OpenStatic(int width);
    [DllImport("spring_static", EntryPoint="spring_pool_close")] static extern void CloseStatic(IntPtr pool);
    [DllImport("spring_static", EntryPoint="spring_pool_step")]
    static extern int StepStatic(IntPtr pool, B* current, int available, B* result, int capacity, int count);
    [DllImport("spring_static", EntryPoint="spring_pool_trace")]
    static extern int TraceStatic(IntPtr pool, B* current, int available, B* result, int capacity, int count, Interval* times, int slots);

    [DllImport("spring_baseline", EntryPoint="spring_pool_open")] static extern IntPtr OpenBaseline(int width);
    [DllImport("spring_baseline", EntryPoint="spring_pool_close")] static extern void CloseBaseline(IntPtr pool);
    [DllImport("spring_baseline", EntryPoint="spring_pool_step")]
    static extern int StepBaseline(IntPtr pool, B* current, int available, B* result, int capacity, int count);

    [StructLayout(LayoutKind.Sequential)]
    struct ProcessMemory
    {
        public uint Size, FaultCount;
        public UIntPtr PeakWorkingSet, WorkingSet, PeakPagedPool, PagedPool;
        public UIntPtr PeakNonPagedPool, NonPagedPool, PageFile, PeakPageFile;
    }

    [DllImport("psapi.dll", SetLastError = true)]
    static extern bool GetProcessMemoryInfo(IntPtr process, ref ProcessMemory counters, uint size);

    static ProcessMemory ReadMemory(IntPtr process)
    {
        var memory = new ProcessMemory { Size = (uint)Marshal.SizeOf<ProcessMemory>() };
        if (!GetProcessMemoryInfo(process, ref memory, memory.Size))
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        Require(memory.PeakWorkingSet.ToUInt64() >= memory.WorkingSet.ToUInt64()
            && memory.WorkingSet.ToUInt64() > 0, "invalid Windows memory counters");
        return memory;
    }

    [DllImport("kernel32", CharSet=CharSet.Unicode)] static extern IntPtr GetModuleHandleW(string name);
    [DllImport("kernel32", ExactSpelling=true, CharSet=CharSet.Ansi)] static extern IntPtr GetProcAddress(IntPtr module, string symbol);
    static void Require(bool test, string message) { if (!test) throw new InvalidDataException(message); }
    static B ReadBody(BinaryReader r) => new B {
        P = new int2(r.ReadInt32(),r.ReadInt32()), V = new int2(r.ReadInt32(),r.ReadInt32())
    };
    static bool Equal(B a, B b) => math.all(a.P == b.P) && math.all(a.V == b.V);
    static void Verify(NativeArray<B> result, B[] oracle)
    {
        for (int i=0; i<oracle.Length; ++i) {
            if (!Equal(result[i],oracle[i]))
                throw new InvalidDataException($"Incorrect spring row {i}");
        }
    }

    static void CheckFrame(IntPtr stock, IntPtr one, IntPtr four, IntPtr fixedFour, B[] old, B[] next, bool measure,
                           StreamWriter samples, StreamWriter intervals, Process proc)
    {
        int n=old.Length;
        using var current=new NativeArray<B>(old,Allocator.TempJob);
        using var result=new NativeArray<B>(n,Allocator.TempJob);
        B* src=(B*)current.GetUnsafeReadOnlyPtr();
        B* dst=(B*)result.GetUnsafePtr();
        Require(Step(one,src,n,dst,n,-1)==0,"negative count");
        if (n>0) {
            Require(Step(four,src,n-1,dst,n,n)==0 && Step(four,src,n,dst,n-1,n)==0,"truncated span");
            Require(Step(four,src,n,src,n,n)==0 && StepStatic(fixedFour,src,n,src,n,n)==0,"alias");
            Require(StepStatic(fixedFour,src,n-1,dst,n,n)==0 && StepStatic(fixedFour,src,n,dst,n-1,n)==0,"fixed truncated span");
            if (n>2) Require(Step(four,src,n-1,src+1,n-1,n-1)==0 && StepStatic(fixedFour,src,n-1,src+1,n-1,n-1)==0,"partially overlapping spans");
        }
        var job = new PhysicsCheck.Springs { Old = current, Next = result };
        if (n > 0)
        {
            var poison = new B { P = ~next[0].P, V = ~next[0].V };
            dst[0] = poison;
            job.Execute(0);
            Require(Equal(result[0], poison), "managed execution overwrote the sentinel");
        }
        for (int i = 0; i < n; ++i) dst[i] = new B { P = ~next[i].P, V = ~next[i].V };
        Require(StepBaseline(stock, src, n, dst, n, n) == 1, "baseline serial refused the row span");
        Verify(result, next);
        IntPtr process = proc.Handle;
        int rounds=measure ? 2:1;
        for(int round=0; round<rounds; ++round) {
            for(int sample=measure ? -3:-1; sample<(measure?11:0); ++sample) {
                for(int index=0; index<5; ++index) {
                    int arm=(index+sample+3+round*2)%5;
                    for(int i=0;i<n;++i) { dst[i]=new B { P=~next[i].P, V=~next[i].V }; }
                    int repeats = measure && n >= 1025 && sample != -3 ? 1024 : 1;
                    var memoryBefore = ReadMemory(process);
                    long cpu=proc.TotalProcessorTime.Ticks;
                    long bytes=GC.GetAllocatedBytesForCurrentThread();
                    long start=Stopwatch.GetTimestamp();
                    int ok=1;
                    for (int call = 0; call < repeats; ++call) {
                        if (arm < 2) ok &= Step(arm == 0 ? one : four, src, n, dst, n, n);
                        else if (arm == 4) ok &= StepStatic(fixedFour, src, n, dst, n, n);
                        else if (n > 0) {
                            if (arm == 2) job.Run(n);
                            else job.Schedule(n,64).Complete();
                        }
                    }
                    long elapsed=Stopwatch.GetTimestamp()-start;
                    long allocated=GC.GetAllocatedBytesForCurrentThread()-bytes;
                    long consumed=proc.TotalProcessorTime.Ticks-cpu;
                    Require(ok==1,"valid range rejected");
                    var memoryAfter = ReadMemory(process);
                    Verify(result, next);
                    if(measure && sample>=0)
                        samples.WriteLine($"{n},{round},{sample},{arm},{elapsed},{Stopwatch.Frequency},{consumed},{allocated},{repeats},{memoryBefore.WorkingSet.ToUInt64()},{memoryAfter.WorkingSet.ToUInt64()},{memoryAfter.PeakWorkingSet.ToUInt64()}");
                }
            }
        }
        if(measure) for(int schedule=0; schedule<2; ++schedule) {
            var rows=new Interval[4];
            fixed(Interval* ptr=rows) {
                int granted = schedule == 0 ? Trace(four,src,n,dst,n,n,ptr,rows.Length)
                    : TraceStatic(fixedFour,src,n,dst,n,n,ptr,rows.Length);
                Require(granted==Math.Min(n,4),"incorrect trace width");
                int consumed=0;
                for(int j=0;j<granted;++j) {
                    var v=rows[j];
                    Require(v.First==consumed && v.Count>0 && v.Thread!=0 && v.End>=v.Start,"invalid callback interval");
                    consumed+=checked((int)v.Count);
                    intervals.WriteLine($"{n},{schedule},{j},{v.First},{v.Count},{v.Thread},{v.Start},{v.End},{Stopwatch.Frequency}");
                }
                Require(consumed==n,"incomplete range");
            }
            Verify(result, next);
        }
        for(int i=0;i<n;++i) Require(Equal(current[i],old[i]),"source buffer changed");
    }

    public static void Run()
    {
        if (!BurstCompiler.Options.EnableBurstCompilation) throw new InvalidOperationException("Burst disabled");
        BurstCompiler.Options.EnableBurstSafetyChecks=true;
        BurstCompiler.Options.ForceEnableBurstSafetyChecks=true;
        string outDir=Environment.GetEnvironmentVariable("INTGINE_SPRING_OUT") ?? throw new IOException("Missing output directory");
        int previousWidth=JobsUtility.JobWorkerCount;
        IntPtr fixedFour=IntPtr.Zero;
        IntPtr one=IntPtr.Zero, four=IntPtr.Zero, first=IntPtr.Zero, oldFour=IntPtr.Zero;
        try {
            JobsUtility.JobWorkerCount=3;
            using var proc=Process.GetCurrentProcess();
            first=OpenBaseline(1);
            oldFour=OpenBaseline(4);
            bool mainExportsEntry=GetProcAddress(GetModuleHandleW(null),"work_windows_entry")!=IntPtr.Zero;
            File.WriteAllText(Path.Combine(outDir,"pool-control.txt"),$"host_exports={mainExportsEntry} baseline1={first!=IntPtr.Zero} baseline4={oldFour!=IntPtr.Zero}\n");
            Require(first!=IntPtr.Zero && (mainExportsEntry || oldFour==IntPtr.Zero),"baseline pool control");
            one=Open(1); four=Open(4);
            fixedFour=OpenStatic(4);
            Require(one!=IntPtr.Zero && four!=IntPtr.Zero && fixedFour!=IntPtr.Zero,"typed pool failed");
            Require(Step(four,null,0,null,0,0)==1 && StepStatic(fixedFour,null,0,null,0,0)==1,"empty input");
            using var oracle=new BinaryReader(File.OpenRead(Path.Combine(outDir,"oracle.bin")));
            using var samples=new StreamWriter(Path.Combine(outDir,"samples.csv"));
            using var intervals=new StreamWriter(Path.Combine(outDir,"intervals.csv"));
            samples.WriteLine("bodies,round,sample,arm,wall_ticks,frequency,cpu_100ns,managed_bytes,repeats,working_set_before,working_set_after,process_peak");
            intervals.WriteLine("bodies,schedule,lane,first,count,thread,start,end,frequency");
            int scenes=0,frames=0;
            while(oracle.BaseStream.Position<oracle.BaseStream.Length) {
                int probes=oracle.ReadInt32(), n=oracle.ReadInt32(), ticks=oracle.ReadInt32();
                Require((uint)probes<=4097 && (uint)n<=4097 && (uint)ticks<=32,"oracle header");
                oracle.BaseStream.Seek(16L*probes,SeekOrigin.Current);
                B[] old=null;
                for(int tick=0;tick<=ticks;++tick) {
                    var rows=new B[n];
                    for(int i=0;i<n;++i) rows[i]=ReadBody(oracle);
                    int pairs=oracle.ReadInt32();
                    Require(pairs>=0 && (long)pairs*8<=oracle.BaseStream.Length-oracle.BaseStream.Position,"oracle pair block");
                    oracle.BaseStream.Seek(8L*pairs,SeekOrigin.Current);
                    if(old!=null) CheckFrame(first,one,four,fixedFour,old,rows,tick==1,samples,intervals,proc);
                    old=rows; ++frames;
                }
                ++scenes;
            }
            Require(scenes==7 && frames==53,"fixture size changed");
        } finally {
            if(fixedFour!=IntPtr.Zero) CloseStatic(fixedFour);
            if(four!=IntPtr.Zero) Close(four);
            if(one!=IntPtr.Zero) Close(one);
            if(oldFour!=IntPtr.Zero) CloseBaseline(oldFour);
            if(first!=IntPtr.Zero) CloseBaseline(first);
            JobsUtility.JobWorkerCount=previousWidth;
        }
    }
}
