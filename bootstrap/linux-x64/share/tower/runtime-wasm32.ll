; ModuleID = '/native/guest-wasm32-unbound.ll'
source_filename = "Tower"
target datalayout = "e-m:e-p:32:32-p10:8:8-p20:8:8-i64:64-n32:64-S128-ni:1:10:20"
target triple = "wasm32-unknown-unknown"

@tower.string = private global [33 x i8] c"Unsupported floating-point width\00", align 1
@0 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@1 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@2 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@3 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@4 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@5 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@6 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@7 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@8 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@9 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@10 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@11 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@12 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@13 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@14 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@15 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@16 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@17 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@18 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@19 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@20 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@21 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@22 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@23 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@24 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@25 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@26 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@27 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@28 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@29 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@30 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@31 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@32 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@tower.string.1 = private global [37 x i8] c"Unsupported floating-point operation\00", align 1
@33 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@34 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@35 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@36 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@37 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@38 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@39 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@40 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@41 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@42 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@43 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@44 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@45 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@46 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@47 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@48 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@49 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@tower.string.2 = private global [31 x i8] c"Floating decimal scratch limit\00", align 1
@50 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@51 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@52 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@53 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@tower.string.3 = private global [31 x i8] c"Floating decimal scratch limit\00", align 1
@54 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@55 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@56 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@57 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@58 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@59 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@60 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@61 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@62 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@63 = private unnamed_addr constant [25 x i8] c"Signed division overflow\00", align 1
@64 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@65 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@66 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@67 = private unnamed_addr constant [25 x i8] c"Signed division overflow\00", align 1
@tower.string.4 = private global [2 x i8] c"0\00", align 1
@tower.string.5 = private global [4 x i8] c"nan\00", align 1
@tower.string.6 = private global [5 x i8] c"-inf\00", align 1
@tower.string.7 = private global [4 x i8] c"inf\00", align 1
@68 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@69 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@70 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@71 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@tower.string.8 = private global [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@72 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@73 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@74 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@75 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@76 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@77 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@78 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@79 = private unnamed_addr constant [17 x i8] c"Division by zero\00", align 1
@80 = private unnamed_addr constant [67 x i8] c"Numeric conversion out of range; use bits for bit reinterpretation\00", align 1
@__heap_base = external global i8
@tower.runtime.wasm.heap = private global [3 x i32] zeroinitializer, align 4

declare void @tower_trap(ptr, i32) #0

define internal void @tower.fn.float_layout(i32 %0, ptr %1) {
entry:
  %width = alloca i32, align 4
  %"aggregate value 3.0" = alloca ptr, align 4
  %"control value 3.0" = alloca i32, align 4
  %"control value 3.1" = alloca i32, align 4
  %"control value 3.2" = alloca i8, align 1
  %"control value 3.3" = alloca [24 x i8], align 8
  %"control value 3.4" = alloca ptr, align 4
  %"control value 3.5" = alloca ptr, align 4
  %"control value 3.6" = alloca ptr, align 4
  %"control value 3.7" = alloca i32, align 4
  %"control value 3.8" = alloca ptr, align 4
  %"control value 3.9" = alloca ptr, align 4
  %"control value 3.10" = alloca i32, align 4
  %"control value 3.11" = alloca ptr, align 4
  %"control value 3.12" = alloca ptr, align 4
  %"control value 3.13" = alloca i64, align 8
  %"control value 3.14" = alloca ptr, align 4
  %"control value 3.15" = alloca ptr, align 4
  %"control value 3.16" = alloca i64, align 8
  %"control value 3.17" = alloca ptr, align 4
  %"control value 3.18" = alloca ptr, align 4
  %"control value 3.19" = alloca ptr, align 4
  %"control value 3.20" = alloca ptr, align 4
  %"control value 3.21" = alloca ptr, align 4
  %"control value 3.22" = alloca i32, align 4
  %"control value 3.23" = alloca ptr, align 4
  %"control value 3.24" = alloca ptr, align 4
  %"control value 3.25" = alloca ptr, align 4
  %"control value 3.26" = alloca ptr, align 4
  %"control value 3.27" = alloca i32, align 4
  %"control value 3.28" = alloca ptr, align 4
  %"control value 3.29" = alloca ptr, align 4
  %"control value 3.30" = alloca ptr, align 4
  %"control value 3.31" = alloca ptr, align 4
  %"control value 3.32" = alloca i64, align 8
  %"control value 3.33" = alloca ptr, align 4
  %"control value 3.34" = alloca ptr, align 4
  %"control value 3.35" = alloca ptr, align 4
  %"control value 3.36" = alloca ptr, align 4
  %"control value 3.37" = alloca i64, align 8
  %"control value 3.38" = alloca i32, align 4
  %"control value 3.39" = alloca i32, align 4
  %"control value 3.40" = alloca i8, align 1
  %"control value 3.41" = alloca [24 x i8], align 8
  %"control value 3.42" = alloca ptr, align 4
  %"control value 3.43" = alloca ptr, align 4
  %"control value 3.44" = alloca ptr, align 4
  %"control value 3.45" = alloca i32, align 4
  %"control value 3.46" = alloca ptr, align 4
  %"control value 3.47" = alloca ptr, align 4
  %"control value 3.48" = alloca i32, align 4
  %"control value 3.49" = alloca ptr, align 4
  %"control value 3.50" = alloca ptr, align 4
  %"control value 3.51" = alloca i64, align 8
  %"control value 3.52" = alloca ptr, align 4
  %"control value 3.53" = alloca ptr, align 4
  %"control value 3.54" = alloca i64, align 8
  %"control value 3.55" = alloca ptr, align 4
  %"control value 3.56" = alloca ptr, align 4
  %"control value 3.57" = alloca ptr, align 4
  %"control value 3.58" = alloca ptr, align 4
  %"control value 3.59" = alloca ptr, align 4
  %"control value 3.60" = alloca i32, align 4
  %"control value 3.61" = alloca ptr, align 4
  %"control value 3.62" = alloca ptr, align 4
  %"control value 3.63" = alloca ptr, align 4
  %"control value 3.64" = alloca ptr, align 4
  %"control value 3.65" = alloca i32, align 4
  %"control value 3.66" = alloca ptr, align 4
  %"control value 3.67" = alloca ptr, align 4
  %"control value 3.68" = alloca ptr, align 4
  %"control value 3.69" = alloca ptr, align 4
  %"control value 3.70" = alloca i64, align 8
  %"control value 3.71" = alloca ptr, align 4
  %"control value 3.72" = alloca ptr, align 4
  %"control value 3.73" = alloca ptr, align 4
  %"control value 3.74" = alloca ptr, align 4
  %"control value 3.75" = alloca i64, align 8
  %"control value 3.76" = alloca [24 x i8], align 8
  %"control value 3.77" = alloca ptr, align 4
  %"control value 3.78" = alloca i32, align 4
  %"control value 3.79" = alloca ptr, align 4
  %"control value 3.80" = alloca ptr, align 4
  %"control value 3.81" = alloca ptr, align 4
  %"control value 3.82" = alloca ptr, align 4
  %"control value 3.83" = alloca ptr, align 4
  %"control value 3.84" = alloca i32, align 4
  %"control value 3.85" = alloca ptr, align 4
  %"control value 3.86" = alloca ptr, align 4
  %"control value 3.87" = alloca ptr, align 4
  %"control value 3.88" = alloca ptr, align 4
  %"control value 3.89" = alloca i32, align 4
  %"control value 3.90" = alloca ptr, align 4
  %"control value 3.91" = alloca ptr, align 4
  %"control value 3.92" = alloca ptr, align 4
  %"control value 3.93" = alloca ptr, align 4
  %"control value 3.94" = alloca i64, align 8
  %"control value 3.95" = alloca ptr, align 4
  %"control value 3.96" = alloca ptr, align 4
  %"control value 3.97" = alloca ptr, align 4
  %"control value 3.98" = alloca ptr, align 4
  %"control value 3.99" = alloca i64, align 8
  store i32 %0, ptr %width, align 1
  store ptr %1, ptr %"aggregate value 3.0", align 1
  %2 = load i32, ptr %width, align 1
  store i32 %2, ptr %"control value 3.0", align 1
  store i32 32, ptr %"control value 3.1", align 1
  %3 = load i32, ptr %"control value 3.0", align 1
  %4 = load i32, ptr %"control value 3.1", align 1
  %5 = icmp eq i32 %3, %4
  %6 = zext i1 %5 to i8
  store i8 %6, ptr %"control value 3.2", align 1
  %7 = load i8, ptr %"control value 3.2", align 1
  %8 = icmp ne i8 %7, 0
  br i1 %8, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  store ptr %"control value 3.3", ptr %"control value 3.4", align 1
  %9 = load ptr, ptr %"control value 3.4", align 1
  store ptr %9, ptr %"control value 3.5", align 1
  %10 = load ptr, ptr %"control value 3.5", align 1
  %11 = getelementptr i8, ptr %10, i32 0
  store ptr %11, ptr %"control value 3.6", align 1
  store i32 23, ptr %"control value 3.7", align 1
  %12 = load ptr, ptr %"control value 3.6", align 1
  %13 = load i32, ptr %"control value 3.7", align 1
  store i32 %13, ptr %12, align 1
  %14 = load ptr, ptr %"control value 3.4", align 1
  store ptr %14, ptr %"control value 3.8", align 1
  %15 = load ptr, ptr %"control value 3.8", align 1
  %16 = getelementptr i8, ptr %15, i32 4
  store ptr %16, ptr %"control value 3.9", align 1
  store i32 127, ptr %"control value 3.10", align 1
  %17 = load ptr, ptr %"control value 3.9", align 1
  %18 = load i32, ptr %"control value 3.10", align 1
  store i32 %18, ptr %17, align 1
  %19 = load ptr, ptr %"control value 3.4", align 1
  store ptr %19, ptr %"control value 3.11", align 1
  %20 = load ptr, ptr %"control value 3.11", align 1
  %21 = getelementptr i8, ptr %20, i32 8
  store ptr %21, ptr %"control value 3.12", align 1
  store i64 2147483648, ptr %"control value 3.13", align 1
  %22 = load ptr, ptr %"control value 3.12", align 1
  %23 = load i64, ptr %"control value 3.13", align 1
  store i64 %23, ptr %22, align 1
  %24 = load ptr, ptr %"control value 3.4", align 1
  store ptr %24, ptr %"control value 3.14", align 1
  %25 = load ptr, ptr %"control value 3.14", align 1
  %26 = getelementptr i8, ptr %25, i32 16
  store ptr %26, ptr %"control value 3.15", align 1
  store i64 2139095040, ptr %"control value 3.16", align 1
  %27 = load ptr, ptr %"control value 3.15", align 1
  %28 = load i64, ptr %"control value 3.16", align 1
  store i64 %28, ptr %27, align 1
  store ptr %"control value 3.3", ptr %"control value 3.17", align 1
  %29 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %29, ptr %"control value 3.18", align 1
  %30 = load ptr, ptr %"control value 3.18", align 1
  %31 = getelementptr i8, ptr %30, i32 0
  store ptr %31, ptr %"control value 3.19", align 1
  %32 = load ptr, ptr %"control value 3.17", align 1
  store ptr %32, ptr %"control value 3.20", align 1
  %33 = load ptr, ptr %"control value 3.20", align 1
  %34 = getelementptr i8, ptr %33, i32 0
  store ptr %34, ptr %"control value 3.21", align 1
  %35 = load ptr, ptr %"control value 3.21", align 1
  %36 = load i32, ptr %35, align 1
  store i32 %36, ptr %"control value 3.22", align 1
  %37 = load ptr, ptr %"control value 3.19", align 1
  %38 = load i32, ptr %"control value 3.22", align 1
  store i32 %38, ptr %37, align 1
  %39 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %39, ptr %"control value 3.23", align 1
  %40 = load ptr, ptr %"control value 3.23", align 1
  %41 = getelementptr i8, ptr %40, i32 4
  store ptr %41, ptr %"control value 3.24", align 1
  %42 = load ptr, ptr %"control value 3.17", align 1
  store ptr %42, ptr %"control value 3.25", align 1
  %43 = load ptr, ptr %"control value 3.25", align 1
  %44 = getelementptr i8, ptr %43, i32 4
  store ptr %44, ptr %"control value 3.26", align 1
  %45 = load ptr, ptr %"control value 3.26", align 1
  %46 = load i32, ptr %45, align 1
  store i32 %46, ptr %"control value 3.27", align 1
  %47 = load ptr, ptr %"control value 3.24", align 1
  %48 = load i32, ptr %"control value 3.27", align 1
  store i32 %48, ptr %47, align 1
  %49 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %49, ptr %"control value 3.28", align 1
  %50 = load ptr, ptr %"control value 3.28", align 1
  %51 = getelementptr i8, ptr %50, i32 8
  store ptr %51, ptr %"control value 3.29", align 1
  %52 = load ptr, ptr %"control value 3.17", align 1
  store ptr %52, ptr %"control value 3.30", align 1
  %53 = load ptr, ptr %"control value 3.30", align 1
  %54 = getelementptr i8, ptr %53, i32 8
  store ptr %54, ptr %"control value 3.31", align 1
  %55 = load ptr, ptr %"control value 3.31", align 1
  %56 = load i64, ptr %55, align 1
  store i64 %56, ptr %"control value 3.32", align 1
  %57 = load ptr, ptr %"control value 3.29", align 1
  %58 = load i64, ptr %"control value 3.32", align 1
  store i64 %58, ptr %57, align 1
  %59 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %59, ptr %"control value 3.33", align 1
  %60 = load ptr, ptr %"control value 3.33", align 1
  %61 = getelementptr i8, ptr %60, i32 16
  store ptr %61, ptr %"control value 3.34", align 1
  %62 = load ptr, ptr %"control value 3.17", align 1
  store ptr %62, ptr %"control value 3.35", align 1
  %63 = load ptr, ptr %"control value 3.35", align 1
  %64 = getelementptr i8, ptr %63, i32 16
  store ptr %64, ptr %"control value 3.36", align 1
  %65 = load ptr, ptr %"control value 3.36", align 1
  %66 = load i64, ptr %65, align 1
  store i64 %66, ptr %"control value 3.37", align 1
  %67 = load ptr, ptr %"control value 3.34", align 1
  %68 = load i64, ptr %"control value 3.37", align 1
  store i64 %68, ptr %67, align 1
  ret void

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %69 = load i32, ptr %width, align 1
  store i32 %69, ptr %"control value 3.38", align 1
  store i32 64, ptr %"control value 3.39", align 1
  %70 = load i32, ptr %"control value 3.38", align 1
  %71 = load i32, ptr %"control value 3.39", align 1
  %72 = icmp eq i32 %70, %71
  %73 = zext i1 %72 to i8
  store i8 %73, ptr %"control value 3.40", align 1
  %74 = load i8, ptr %"control value 3.40", align 1
  %75 = icmp ne i8 %74, 0
  br i1 %75, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  store ptr %"control value 3.41", ptr %"control value 3.42", align 1
  %76 = load ptr, ptr %"control value 3.42", align 1
  store ptr %76, ptr %"control value 3.43", align 1
  %77 = load ptr, ptr %"control value 3.43", align 1
  %78 = getelementptr i8, ptr %77, i32 0
  store ptr %78, ptr %"control value 3.44", align 1
  store i32 52, ptr %"control value 3.45", align 1
  %79 = load ptr, ptr %"control value 3.44", align 1
  %80 = load i32, ptr %"control value 3.45", align 1
  store i32 %80, ptr %79, align 1
  %81 = load ptr, ptr %"control value 3.42", align 1
  store ptr %81, ptr %"control value 3.46", align 1
  %82 = load ptr, ptr %"control value 3.46", align 1
  %83 = getelementptr i8, ptr %82, i32 4
  store ptr %83, ptr %"control value 3.47", align 1
  store i32 1023, ptr %"control value 3.48", align 1
  %84 = load ptr, ptr %"control value 3.47", align 1
  %85 = load i32, ptr %"control value 3.48", align 1
  store i32 %85, ptr %84, align 1
  %86 = load ptr, ptr %"control value 3.42", align 1
  store ptr %86, ptr %"control value 3.49", align 1
  %87 = load ptr, ptr %"control value 3.49", align 1
  %88 = getelementptr i8, ptr %87, i32 8
  store ptr %88, ptr %"control value 3.50", align 1
  store i64 -9223372036854775808, ptr %"control value 3.51", align 1
  %89 = load ptr, ptr %"control value 3.50", align 1
  %90 = load i64, ptr %"control value 3.51", align 1
  store i64 %90, ptr %89, align 1
  %91 = load ptr, ptr %"control value 3.42", align 1
  store ptr %91, ptr %"control value 3.52", align 1
  %92 = load ptr, ptr %"control value 3.52", align 1
  %93 = getelementptr i8, ptr %92, i32 16
  store ptr %93, ptr %"control value 3.53", align 1
  store i64 9218868437227405312, ptr %"control value 3.54", align 1
  %94 = load ptr, ptr %"control value 3.53", align 1
  %95 = load i64, ptr %"control value 3.54", align 1
  store i64 %95, ptr %94, align 1
  store ptr %"control value 3.41", ptr %"control value 3.55", align 1
  %96 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %96, ptr %"control value 3.56", align 1
  %97 = load ptr, ptr %"control value 3.56", align 1
  %98 = getelementptr i8, ptr %97, i32 0
  store ptr %98, ptr %"control value 3.57", align 1
  %99 = load ptr, ptr %"control value 3.55", align 1
  store ptr %99, ptr %"control value 3.58", align 1
  %100 = load ptr, ptr %"control value 3.58", align 1
  %101 = getelementptr i8, ptr %100, i32 0
  store ptr %101, ptr %"control value 3.59", align 1
  %102 = load ptr, ptr %"control value 3.59", align 1
  %103 = load i32, ptr %102, align 1
  store i32 %103, ptr %"control value 3.60", align 1
  %104 = load ptr, ptr %"control value 3.57", align 1
  %105 = load i32, ptr %"control value 3.60", align 1
  store i32 %105, ptr %104, align 1
  %106 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %106, ptr %"control value 3.61", align 1
  %107 = load ptr, ptr %"control value 3.61", align 1
  %108 = getelementptr i8, ptr %107, i32 4
  store ptr %108, ptr %"control value 3.62", align 1
  %109 = load ptr, ptr %"control value 3.55", align 1
  store ptr %109, ptr %"control value 3.63", align 1
  %110 = load ptr, ptr %"control value 3.63", align 1
  %111 = getelementptr i8, ptr %110, i32 4
  store ptr %111, ptr %"control value 3.64", align 1
  %112 = load ptr, ptr %"control value 3.64", align 1
  %113 = load i32, ptr %112, align 1
  store i32 %113, ptr %"control value 3.65", align 1
  %114 = load ptr, ptr %"control value 3.62", align 1
  %115 = load i32, ptr %"control value 3.65", align 1
  store i32 %115, ptr %114, align 1
  %116 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %116, ptr %"control value 3.66", align 1
  %117 = load ptr, ptr %"control value 3.66", align 1
  %118 = getelementptr i8, ptr %117, i32 8
  store ptr %118, ptr %"control value 3.67", align 1
  %119 = load ptr, ptr %"control value 3.55", align 1
  store ptr %119, ptr %"control value 3.68", align 1
  %120 = load ptr, ptr %"control value 3.68", align 1
  %121 = getelementptr i8, ptr %120, i32 8
  store ptr %121, ptr %"control value 3.69", align 1
  %122 = load ptr, ptr %"control value 3.69", align 1
  %123 = load i64, ptr %122, align 1
  store i64 %123, ptr %"control value 3.70", align 1
  %124 = load ptr, ptr %"control value 3.67", align 1
  %125 = load i64, ptr %"control value 3.70", align 1
  store i64 %125, ptr %124, align 1
  %126 = load ptr, ptr %"aggregate value 3.0", align 1
  store ptr %126, ptr %"control value 3.71", align 1
  %127 = load ptr, ptr %"control value 3.71", align 1
  %128 = getelementptr i8, ptr %127, i32 16
  store ptr %128, ptr %"control value 3.72", align 1
  %129 = load ptr, ptr %"control value 3.55", align 1
  store ptr %129, ptr %"control value 3.73", align 1
  %130 = load ptr, ptr %"control value 3.73", align 1
  %131 = getelementptr i8, ptr %130, i32 16
  store ptr %131, ptr %"control value 3.74", align 1
  %132 = load ptr, ptr %"control value 3.74", align 1
  %133 = load i64, ptr %132, align 1
  store i64 %133, ptr %"control value 3.75", align 1
  %134 = load ptr, ptr %"control value 3.72", align 1
  %135 = load i64, ptr %"control value 3.75", align 1
  store i64 %135, ptr %134, align 1
  ret void

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  call void @tower_trap(ptr @tower.string, i32 0)
  unreachable
}

define internal i64 @tower.fn.float_nan(ptr %0) {
entry:
  %layout = alloca [24 x i8], align 8
  %"aggregate value 4.0" = alloca ptr, align 4
  %"control value 4.0" = alloca ptr, align 4
  %"control value 4.1" = alloca [24 x i8], align 8
  %"control value 4.2" = alloca ptr, align 4
  %"control value 4.3" = alloca ptr, align 4
  %"control value 4.4" = alloca ptr, align 4
  %"control value 4.5" = alloca ptr, align 4
  %"control value 4.6" = alloca ptr, align 4
  %"control value 4.7" = alloca ptr, align 4
  %"control value 4.8" = alloca ptr, align 4
  %"control value 4.9" = alloca i32, align 4
  %"control value 4.10" = alloca ptr, align 4
  %"control value 4.11" = alloca ptr, align 4
  %"control value 4.12" = alloca ptr, align 4
  %"control value 4.13" = alloca ptr, align 4
  %"control value 4.14" = alloca i32, align 4
  %"control value 4.15" = alloca ptr, align 4
  %"control value 4.16" = alloca ptr, align 4
  %"control value 4.17" = alloca ptr, align 4
  %"control value 4.18" = alloca ptr, align 4
  %"control value 4.19" = alloca i64, align 8
  %"control value 4.20" = alloca ptr, align 4
  %"control value 4.21" = alloca ptr, align 4
  %"control value 4.22" = alloca ptr, align 4
  %"control value 4.23" = alloca ptr, align 4
  %"control value 4.24" = alloca i64, align 8
  %"control value 4.25" = alloca ptr, align 4
  %"control value 4.26" = alloca ptr, align 4
  %"control value 4.27" = alloca ptr, align 4
  %"control value 4.28" = alloca ptr, align 4
  %"control value 4.29" = alloca ptr, align 4
  %"control value 4.30" = alloca ptr, align 4
  %"control value 4.31" = alloca i32, align 4
  %"control value 4.32" = alloca ptr, align 4
  %"control value 4.33" = alloca ptr, align 4
  %"control value 4.34" = alloca ptr, align 4
  %"control value 4.35" = alloca ptr, align 4
  %"control value 4.36" = alloca i32, align 4
  %"control value 4.37" = alloca ptr, align 4
  %"control value 4.38" = alloca ptr, align 4
  %"control value 4.39" = alloca ptr, align 4
  %"control value 4.40" = alloca ptr, align 4
  %"control value 4.41" = alloca i64, align 8
  %"control value 4.42" = alloca ptr, align 4
  %"control value 4.43" = alloca ptr, align 4
  %"control value 4.44" = alloca ptr, align 4
  %"control value 4.45" = alloca ptr, align 4
  %"control value 4.46" = alloca i64, align 8
  %"control value 4.47" = alloca i64, align 8
  %"control value 4.48" = alloca i64, align 8
  %"control value 4.49" = alloca i32, align 4
  %"control value 4.50" = alloca i32, align 4
  %"control value 4.51" = alloca i32, align 4
  %"control value 4.52" = alloca i32, align 4
  %"control value 4.53" = alloca i64, align 8
  %"control value 4.54" = alloca i8, align 1
  %"control value 4.55" = alloca i64, align 8
  %"control value 4.56" = alloca i32, align 4
  %"control value 4.57" = alloca i64, align 8
  store ptr %0, ptr %"aggregate value 4.0", align 1
  store ptr %layout, ptr %"control value 4.0", align 1
  %1 = load ptr, ptr %"aggregate value 4.0", align 1
  store ptr %1, ptr %"control value 4.2", align 1
  store ptr %"control value 4.1", ptr %"control value 4.3", align 1
  %2 = load ptr, ptr %"control value 4.2", align 1
  store ptr %2, ptr %"control value 4.4", align 1
  %3 = load ptr, ptr %"control value 4.3", align 1
  store ptr %3, ptr %"control value 4.5", align 1
  %4 = load ptr, ptr %"control value 4.5", align 1
  %5 = getelementptr i8, ptr %4, i32 0
  store ptr %5, ptr %"control value 4.6", align 1
  %6 = load ptr, ptr %"control value 4.4", align 1
  store ptr %6, ptr %"control value 4.7", align 1
  %7 = load ptr, ptr %"control value 4.7", align 1
  %8 = getelementptr i8, ptr %7, i32 0
  store ptr %8, ptr %"control value 4.8", align 1
  %9 = load ptr, ptr %"control value 4.8", align 1
  %10 = load i32, ptr %9, align 1
  store i32 %10, ptr %"control value 4.9", align 1
  %11 = load ptr, ptr %"control value 4.6", align 1
  %12 = load i32, ptr %"control value 4.9", align 1
  store i32 %12, ptr %11, align 1
  %13 = load ptr, ptr %"control value 4.3", align 1
  store ptr %13, ptr %"control value 4.10", align 1
  %14 = load ptr, ptr %"control value 4.10", align 1
  %15 = getelementptr i8, ptr %14, i32 4
  store ptr %15, ptr %"control value 4.11", align 1
  %16 = load ptr, ptr %"control value 4.4", align 1
  store ptr %16, ptr %"control value 4.12", align 1
  %17 = load ptr, ptr %"control value 4.12", align 1
  %18 = getelementptr i8, ptr %17, i32 4
  store ptr %18, ptr %"control value 4.13", align 1
  %19 = load ptr, ptr %"control value 4.13", align 1
  %20 = load i32, ptr %19, align 1
  store i32 %20, ptr %"control value 4.14", align 1
  %21 = load ptr, ptr %"control value 4.11", align 1
  %22 = load i32, ptr %"control value 4.14", align 1
  store i32 %22, ptr %21, align 1
  %23 = load ptr, ptr %"control value 4.3", align 1
  store ptr %23, ptr %"control value 4.15", align 1
  %24 = load ptr, ptr %"control value 4.15", align 1
  %25 = getelementptr i8, ptr %24, i32 8
  store ptr %25, ptr %"control value 4.16", align 1
  %26 = load ptr, ptr %"control value 4.4", align 1
  store ptr %26, ptr %"control value 4.17", align 1
  %27 = load ptr, ptr %"control value 4.17", align 1
  %28 = getelementptr i8, ptr %27, i32 8
  store ptr %28, ptr %"control value 4.18", align 1
  %29 = load ptr, ptr %"control value 4.18", align 1
  %30 = load i64, ptr %29, align 1
  store i64 %30, ptr %"control value 4.19", align 1
  %31 = load ptr, ptr %"control value 4.16", align 1
  %32 = load i64, ptr %"control value 4.19", align 1
  store i64 %32, ptr %31, align 1
  %33 = load ptr, ptr %"control value 4.3", align 1
  store ptr %33, ptr %"control value 4.20", align 1
  %34 = load ptr, ptr %"control value 4.20", align 1
  %35 = getelementptr i8, ptr %34, i32 16
  store ptr %35, ptr %"control value 4.21", align 1
  %36 = load ptr, ptr %"control value 4.4", align 1
  store ptr %36, ptr %"control value 4.22", align 1
  %37 = load ptr, ptr %"control value 4.22", align 1
  %38 = getelementptr i8, ptr %37, i32 16
  store ptr %38, ptr %"control value 4.23", align 1
  %39 = load ptr, ptr %"control value 4.23", align 1
  %40 = load i64, ptr %39, align 1
  store i64 %40, ptr %"control value 4.24", align 1
  %41 = load ptr, ptr %"control value 4.21", align 1
  %42 = load i64, ptr %"control value 4.24", align 1
  store i64 %42, ptr %41, align 1
  %43 = load ptr, ptr %"control value 4.0", align 1
  store ptr %43, ptr %"control value 4.25", align 1
  store ptr %"control value 4.1", ptr %"control value 4.26", align 1
  %44 = load ptr, ptr %"control value 4.25", align 1
  store ptr %44, ptr %"control value 4.27", align 1
  %45 = load ptr, ptr %"control value 4.27", align 1
  %46 = getelementptr i8, ptr %45, i32 0
  store ptr %46, ptr %"control value 4.28", align 1
  %47 = load ptr, ptr %"control value 4.26", align 1
  store ptr %47, ptr %"control value 4.29", align 1
  %48 = load ptr, ptr %"control value 4.29", align 1
  %49 = getelementptr i8, ptr %48, i32 0
  store ptr %49, ptr %"control value 4.30", align 1
  %50 = load ptr, ptr %"control value 4.30", align 1
  %51 = load i32, ptr %50, align 1
  store i32 %51, ptr %"control value 4.31", align 1
  %52 = load ptr, ptr %"control value 4.28", align 1
  %53 = load i32, ptr %"control value 4.31", align 1
  store i32 %53, ptr %52, align 1
  %54 = load ptr, ptr %"control value 4.25", align 1
  store ptr %54, ptr %"control value 4.32", align 1
  %55 = load ptr, ptr %"control value 4.32", align 1
  %56 = getelementptr i8, ptr %55, i32 4
  store ptr %56, ptr %"control value 4.33", align 1
  %57 = load ptr, ptr %"control value 4.26", align 1
  store ptr %57, ptr %"control value 4.34", align 1
  %58 = load ptr, ptr %"control value 4.34", align 1
  %59 = getelementptr i8, ptr %58, i32 4
  store ptr %59, ptr %"control value 4.35", align 1
  %60 = load ptr, ptr %"control value 4.35", align 1
  %61 = load i32, ptr %60, align 1
  store i32 %61, ptr %"control value 4.36", align 1
  %62 = load ptr, ptr %"control value 4.33", align 1
  %63 = load i32, ptr %"control value 4.36", align 1
  store i32 %63, ptr %62, align 1
  %64 = load ptr, ptr %"control value 4.25", align 1
  store ptr %64, ptr %"control value 4.37", align 1
  %65 = load ptr, ptr %"control value 4.37", align 1
  %66 = getelementptr i8, ptr %65, i32 8
  store ptr %66, ptr %"control value 4.38", align 1
  %67 = load ptr, ptr %"control value 4.26", align 1
  store ptr %67, ptr %"control value 4.39", align 1
  %68 = load ptr, ptr %"control value 4.39", align 1
  %69 = getelementptr i8, ptr %68, i32 8
  store ptr %69, ptr %"control value 4.40", align 1
  %70 = load ptr, ptr %"control value 4.40", align 1
  %71 = load i64, ptr %70, align 1
  store i64 %71, ptr %"control value 4.41", align 1
  %72 = load ptr, ptr %"control value 4.38", align 1
  %73 = load i64, ptr %"control value 4.41", align 1
  store i64 %73, ptr %72, align 1
  %74 = load ptr, ptr %"control value 4.25", align 1
  store ptr %74, ptr %"control value 4.42", align 1
  %75 = load ptr, ptr %"control value 4.42", align 1
  %76 = getelementptr i8, ptr %75, i32 16
  store ptr %76, ptr %"control value 4.43", align 1
  %77 = load ptr, ptr %"control value 4.26", align 1
  store ptr %77, ptr %"control value 4.44", align 1
  %78 = load ptr, ptr %"control value 4.44", align 1
  %79 = getelementptr i8, ptr %78, i32 16
  store ptr %79, ptr %"control value 4.45", align 1
  %80 = load ptr, ptr %"control value 4.45", align 1
  %81 = load i64, ptr %80, align 1
  store i64 %81, ptr %"control value 4.46", align 1
  %82 = load ptr, ptr %"control value 4.43", align 1
  %83 = load i64, ptr %"control value 4.46", align 1
  store i64 %83, ptr %82, align 1
  %84 = getelementptr i8, ptr %layout, i32 16
  %85 = load i64, ptr %84, align 1
  store i64 %85, ptr %"control value 4.47", align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %entry
  store i64 1, ptr %"control value 4.48", align 1
  %86 = getelementptr i8, ptr %layout, i32 0
  %87 = load i32, ptr %86, align 1
  store i32 %87, ptr %"control value 4.49", align 1
  %88 = load i32, ptr %"control value 4.49", align 1
  %89 = sub i32 %88, 1
  store i32 %89, ptr %"control value 4.50", align 1
  %90 = load i32, ptr %"control value 4.50", align 1
  %91 = and i32 %90, 63
  store i32 %91, ptr %"control value 4.51", align 1
  %92 = load i32, ptr %"control value 4.51", align 1
  store i32 %92, ptr %"control value 4.52", align 1
  %93 = load i64, ptr %"control value 4.48", align 1
  store i64 %93, ptr %"control value 4.53", align 1
  br label %loop

error:                                            ; preds = %entry
  call void @tower_trap(ptr @0, i32 21590)
  unreachable

loop:                                             ; preds = %if.end, %valid
  %94 = load i32, ptr %"control value 4.52", align 1
  %95 = icmp eq i32 %94, 0
  %96 = zext i1 %95 to i8
  store i8 %96, ptr %"control value 4.54", align 1
  %97 = load i8, ptr %"control value 4.54", align 1
  %98 = icmp ne i8 %97, 0
  br i1 %98, label %if.body, label %if.else

loop.end:                                         ; preds = %if.body
  %99 = load i64, ptr %"control value 4.47", align 1
  %100 = load i64, ptr %"control value 4.53", align 1
  %101 = or i64 %99, %100
  store i64 %101, ptr %"control value 4.57", align 1
  %102 = load i64, ptr %"control value 4.57", align 1
  ret i64 %102

if.body:                                          ; preds = %loop
  br label %loop.end

if.else:                                          ; preds = %loop
  br label %if.end

if.end:                                           ; preds = %if.else
  %103 = load i64, ptr %"control value 4.53", align 1
  %104 = mul i64 %103, 2
  store i64 %104, ptr %"control value 4.55", align 1
  %105 = load i64, ptr %"control value 4.55", align 1
  store i64 %105, ptr %"control value 4.53", align 1
  %106 = load i32, ptr %"control value 4.52", align 1
  %107 = sub i32 %106, 1
  store i32 %107, ptr %"control value 4.56", align 1
  %108 = load i32, ptr %"control value 4.56", align 1
  store i32 %108, ptr %"control value 4.52", align 1
  br label %loop
}

define internal i64 @tower.fn.float_signed(i64 %0, i8 zeroext %1, ptr %2) {
entry:
  %magnitude = alloca i64, align 8
  %negative = alloca i8, align 1
  %layout = alloca [24 x i8], align 8
  %"aggregate value 5.0" = alloca ptr, align 4
  %"control value 5.0" = alloca ptr, align 4
  %"control value 5.1" = alloca [24 x i8], align 8
  %"control value 5.2" = alloca ptr, align 4
  %"control value 5.3" = alloca ptr, align 4
  %"control value 5.4" = alloca ptr, align 4
  %"control value 5.5" = alloca ptr, align 4
  %"control value 5.6" = alloca ptr, align 4
  %"control value 5.7" = alloca ptr, align 4
  %"control value 5.8" = alloca ptr, align 4
  %"control value 5.9" = alloca i32, align 4
  %"control value 5.10" = alloca ptr, align 4
  %"control value 5.11" = alloca ptr, align 4
  %"control value 5.12" = alloca ptr, align 4
  %"control value 5.13" = alloca ptr, align 4
  %"control value 5.14" = alloca i32, align 4
  %"control value 5.15" = alloca ptr, align 4
  %"control value 5.16" = alloca ptr, align 4
  %"control value 5.17" = alloca ptr, align 4
  %"control value 5.18" = alloca ptr, align 4
  %"control value 5.19" = alloca i64, align 8
  %"control value 5.20" = alloca ptr, align 4
  %"control value 5.21" = alloca ptr, align 4
  %"control value 5.22" = alloca ptr, align 4
  %"control value 5.23" = alloca ptr, align 4
  %"control value 5.24" = alloca i64, align 8
  %"control value 5.25" = alloca ptr, align 4
  %"control value 5.26" = alloca ptr, align 4
  %"control value 5.27" = alloca ptr, align 4
  %"control value 5.28" = alloca ptr, align 4
  %"control value 5.29" = alloca ptr, align 4
  %"control value 5.30" = alloca ptr, align 4
  %"control value 5.31" = alloca i32, align 4
  %"control value 5.32" = alloca ptr, align 4
  %"control value 5.33" = alloca ptr, align 4
  %"control value 5.34" = alloca ptr, align 4
  %"control value 5.35" = alloca ptr, align 4
  %"control value 5.36" = alloca i32, align 4
  %"control value 5.37" = alloca ptr, align 4
  %"control value 5.38" = alloca ptr, align 4
  %"control value 5.39" = alloca ptr, align 4
  %"control value 5.40" = alloca ptr, align 4
  %"control value 5.41" = alloca i64, align 8
  %"control value 5.42" = alloca ptr, align 4
  %"control value 5.43" = alloca ptr, align 4
  %"control value 5.44" = alloca ptr, align 4
  %"control value 5.45" = alloca ptr, align 4
  %"control value 5.46" = alloca i64, align 8
  %"control value 5.47" = alloca i64, align 8
  %"control value 5.48" = alloca i8, align 1
  %"control value 5.49" = alloca i64, align 8
  %"control value 5.50" = alloca i64, align 8
  %"control value 5.51" = alloca i64, align 8
  store i64 %0, ptr %magnitude, align 1
  store i8 %1, ptr %negative, align 1
  store ptr %2, ptr %"aggregate value 5.0", align 1
  store ptr %layout, ptr %"control value 5.0", align 1
  %3 = load ptr, ptr %"aggregate value 5.0", align 1
  store ptr %3, ptr %"control value 5.2", align 1
  store ptr %"control value 5.1", ptr %"control value 5.3", align 1
  %4 = load ptr, ptr %"control value 5.2", align 1
  store ptr %4, ptr %"control value 5.4", align 1
  %5 = load ptr, ptr %"control value 5.3", align 1
  store ptr %5, ptr %"control value 5.5", align 1
  %6 = load ptr, ptr %"control value 5.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 5.6", align 1
  %8 = load ptr, ptr %"control value 5.4", align 1
  store ptr %8, ptr %"control value 5.7", align 1
  %9 = load ptr, ptr %"control value 5.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 5.8", align 1
  %11 = load ptr, ptr %"control value 5.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 5.9", align 1
  %13 = load ptr, ptr %"control value 5.6", align 1
  %14 = load i32, ptr %"control value 5.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 5.3", align 1
  store ptr %15, ptr %"control value 5.10", align 1
  %16 = load ptr, ptr %"control value 5.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 5.11", align 1
  %18 = load ptr, ptr %"control value 5.4", align 1
  store ptr %18, ptr %"control value 5.12", align 1
  %19 = load ptr, ptr %"control value 5.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 5.13", align 1
  %21 = load ptr, ptr %"control value 5.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 5.14", align 1
  %23 = load ptr, ptr %"control value 5.11", align 1
  %24 = load i32, ptr %"control value 5.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 5.3", align 1
  store ptr %25, ptr %"control value 5.15", align 1
  %26 = load ptr, ptr %"control value 5.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 5.16", align 1
  %28 = load ptr, ptr %"control value 5.4", align 1
  store ptr %28, ptr %"control value 5.17", align 1
  %29 = load ptr, ptr %"control value 5.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 5.18", align 1
  %31 = load ptr, ptr %"control value 5.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 5.19", align 1
  %33 = load ptr, ptr %"control value 5.16", align 1
  %34 = load i64, ptr %"control value 5.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 5.3", align 1
  store ptr %35, ptr %"control value 5.20", align 1
  %36 = load ptr, ptr %"control value 5.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 5.21", align 1
  %38 = load ptr, ptr %"control value 5.4", align 1
  store ptr %38, ptr %"control value 5.22", align 1
  %39 = load ptr, ptr %"control value 5.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 5.23", align 1
  %41 = load ptr, ptr %"control value 5.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 5.24", align 1
  %43 = load ptr, ptr %"control value 5.21", align 1
  %44 = load i64, ptr %"control value 5.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 5.0", align 1
  store ptr %45, ptr %"control value 5.25", align 1
  store ptr %"control value 5.1", ptr %"control value 5.26", align 1
  %46 = load ptr, ptr %"control value 5.25", align 1
  store ptr %46, ptr %"control value 5.27", align 1
  %47 = load ptr, ptr %"control value 5.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 5.28", align 1
  %49 = load ptr, ptr %"control value 5.26", align 1
  store ptr %49, ptr %"control value 5.29", align 1
  %50 = load ptr, ptr %"control value 5.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 5.30", align 1
  %52 = load ptr, ptr %"control value 5.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 5.31", align 1
  %54 = load ptr, ptr %"control value 5.28", align 1
  %55 = load i32, ptr %"control value 5.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 5.25", align 1
  store ptr %56, ptr %"control value 5.32", align 1
  %57 = load ptr, ptr %"control value 5.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 5.33", align 1
  %59 = load ptr, ptr %"control value 5.26", align 1
  store ptr %59, ptr %"control value 5.34", align 1
  %60 = load ptr, ptr %"control value 5.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 5.35", align 1
  %62 = load ptr, ptr %"control value 5.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 5.36", align 1
  %64 = load ptr, ptr %"control value 5.33", align 1
  %65 = load i32, ptr %"control value 5.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 5.25", align 1
  store ptr %66, ptr %"control value 5.37", align 1
  %67 = load ptr, ptr %"control value 5.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 5.38", align 1
  %69 = load ptr, ptr %"control value 5.26", align 1
  store ptr %69, ptr %"control value 5.39", align 1
  %70 = load ptr, ptr %"control value 5.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 5.40", align 1
  %72 = load ptr, ptr %"control value 5.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 5.41", align 1
  %74 = load ptr, ptr %"control value 5.38", align 1
  %75 = load i64, ptr %"control value 5.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 5.25", align 1
  store ptr %76, ptr %"control value 5.42", align 1
  %77 = load ptr, ptr %"control value 5.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 5.43", align 1
  %79 = load ptr, ptr %"control value 5.26", align 1
  store ptr %79, ptr %"control value 5.44", align 1
  %80 = load ptr, ptr %"control value 5.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 5.45", align 1
  %82 = load ptr, ptr %"control value 5.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 5.46", align 1
  %84 = load ptr, ptr %"control value 5.43", align 1
  %85 = load i64, ptr %"control value 5.46", align 1
  store i64 %85, ptr %84, align 1
  %86 = load i64, ptr %magnitude, align 1
  store i64 %86, ptr %"control value 5.47", align 1
  %87 = load i8, ptr %negative, align 1
  store i8 %87, ptr %"control value 5.48", align 1
  store i64 0, ptr %"control value 5.49", align 1
  %88 = load i8, ptr %"control value 5.48", align 1
  %89 = icmp ne i8 %88, 0
  br i1 %89, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %90 = getelementptr i8, ptr %layout, i32 8
  %91 = load i64, ptr %90, align 1
  store i64 %91, ptr %"control value 5.50", align 1
  %92 = load i64, ptr %"control value 5.50", align 1
  store i64 %92, ptr %"control value 5.49", align 1
  br label %if.end

if.else:                                          ; preds = %entry
  store i64 0, ptr %"control value 5.49", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %93 = load i64, ptr %"control value 5.47", align 1
  %94 = load i64, ptr %"control value 5.49", align 1
  %95 = or i64 %93, %94
  store i64 %95, ptr %"control value 5.51", align 1
  %96 = load i64, ptr %"control value 5.51", align 1
  ret i64 %96
}

define internal void @tower.fn.float_unpack(i64 %0, ptr %1, ptr %2) {
entry:
  %raw = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %hidden = alloca i64, align 8
  %fraction = alloca i64, align 8
  %exponent = alloca i64, align 8
  %result = alloca [24 x i8], align 8
  %"control check 6.0" = alloca i8, align 1
  %"aggregate value 6.0" = alloca ptr, align 4
  %"aggregate value 6.1" = alloca ptr, align 4
  %"control value 6.0" = alloca ptr, align 4
  %"control value 6.1" = alloca [24 x i8], align 8
  %"control value 6.2" = alloca ptr, align 4
  %"control value 6.3" = alloca ptr, align 4
  %"control value 6.4" = alloca ptr, align 4
  %"control value 6.5" = alloca ptr, align 4
  %"control value 6.6" = alloca ptr, align 4
  %"control value 6.7" = alloca ptr, align 4
  %"control value 6.8" = alloca ptr, align 4
  %"control value 6.9" = alloca i32, align 4
  %"control value 6.10" = alloca ptr, align 4
  %"control value 6.11" = alloca ptr, align 4
  %"control value 6.12" = alloca ptr, align 4
  %"control value 6.13" = alloca ptr, align 4
  %"control value 6.14" = alloca i32, align 4
  %"control value 6.15" = alloca ptr, align 4
  %"control value 6.16" = alloca ptr, align 4
  %"control value 6.17" = alloca ptr, align 4
  %"control value 6.18" = alloca ptr, align 4
  %"control value 6.19" = alloca i64, align 8
  %"control value 6.20" = alloca ptr, align 4
  %"control value 6.21" = alloca ptr, align 4
  %"control value 6.22" = alloca ptr, align 4
  %"control value 6.23" = alloca ptr, align 4
  %"control value 6.24" = alloca i64, align 8
  %"control value 6.25" = alloca ptr, align 4
  %"control value 6.26" = alloca ptr, align 4
  %"control value 6.27" = alloca ptr, align 4
  %"control value 6.28" = alloca ptr, align 4
  %"control value 6.29" = alloca ptr, align 4
  %"control value 6.30" = alloca ptr, align 4
  %"control value 6.31" = alloca i32, align 4
  %"control value 6.32" = alloca ptr, align 4
  %"control value 6.33" = alloca ptr, align 4
  %"control value 6.34" = alloca ptr, align 4
  %"control value 6.35" = alloca ptr, align 4
  %"control value 6.36" = alloca i32, align 4
  %"control value 6.37" = alloca ptr, align 4
  %"control value 6.38" = alloca ptr, align 4
  %"control value 6.39" = alloca ptr, align 4
  %"control value 6.40" = alloca ptr, align 4
  %"control value 6.41" = alloca i64, align 8
  %"control value 6.42" = alloca ptr, align 4
  %"control value 6.43" = alloca ptr, align 4
  %"control value 6.44" = alloca ptr, align 4
  %"control value 6.45" = alloca ptr, align 4
  %"control value 6.46" = alloca i64, align 8
  %"control value 6.47" = alloca i64, align 8
  %"control value 6.48" = alloca i32, align 4
  %"control value 6.49" = alloca i32, align 4
  %"control value 6.50" = alloca i32, align 4
  %"control value 6.51" = alloca i64, align 8
  %"control value 6.52" = alloca i8, align 1
  %"control value 6.53" = alloca i64, align 8
  %"control value 6.54" = alloca i32, align 4
  %"control value 6.55" = alloca i64, align 8
  %"control value 6.56" = alloca i64, align 8
  %"control value 6.57" = alloca i64, align 8
  %"control value 6.58" = alloca i64, align 8
  %"control value 6.59" = alloca i64, align 8
  %"control value 6.60" = alloca i64, align 8
  %"control value 6.61" = alloca i64, align 8
  %"control value 6.62" = alloca ptr, align 4
  %"control value 6.63" = alloca ptr, align 4
  %"control value 6.64" = alloca ptr, align 4
  %"control value 6.65" = alloca i64, align 8
  %"control value 6.66" = alloca i64, align 8
  %"control value 6.67" = alloca i64, align 8
  %"control value 6.68" = alloca i8, align 1
  %"control value 6.69" = alloca ptr, align 4
  %"control value 6.70" = alloca ptr, align 4
  %"control value 6.71" = alloca ptr, align 4
  %"control value 6.72" = alloca ptr, align 4
  %"control value 6.73" = alloca i64, align 8
  %"control value 6.74" = alloca ptr, align 4
  %"control value 6.75" = alloca ptr, align 4
  %"control value 6.76" = alloca i32, align 4
  %"control value 6.77" = alloca i32, align 4
  %"control value 6.78" = alloca i64, align 8
  %"control value 6.79" = alloca i64, align 8
  %"control value 6.80" = alloca i8, align 1
  %"control value 6.81" = alloca ptr, align 4
  %"control value 6.82" = alloca i64, align 8
  %"control value 6.83" = alloca i8, align 1
  %"control value 6.84" = alloca i32, align 4
  %"control value 6.85" = alloca i32, align 4
  %"control value 6.86" = alloca [24 x i8], align 8
  %"control value 6.87" = alloca ptr, align 4
  %"control value 6.88" = alloca ptr, align 4
  %"control value 6.89" = alloca ptr, align 4
  %"control value 6.90" = alloca ptr, align 4
  %"control value 6.91" = alloca ptr, align 4
  %"control value 6.92" = alloca ptr, align 4
  %"control value 6.93" = alloca i8, align 1
  %"control value 6.94" = alloca ptr, align 4
  %"control value 6.95" = alloca ptr, align 4
  %"control value 6.96" = alloca ptr, align 4
  %"control value 6.97" = alloca ptr, align 4
  %"control value 6.98" = alloca i32, align 4
  %"control value 6.99" = alloca ptr, align 4
  %"control value 6.100" = alloca ptr, align 4
  %"control value 6.101" = alloca ptr, align 4
  %"control value 6.102" = alloca ptr, align 4
  %"control value 6.103" = alloca i64, align 8
  %"control value 6.104" = alloca ptr, align 4
  %"control value 6.105" = alloca ptr, align 4
  %"control value 6.106" = alloca ptr, align 4
  %"control value 6.107" = alloca ptr, align 4
  %"control value 6.108" = alloca i32, align 4
  %"control value 6.109" = alloca ptr, align 4
  %"control value 6.110" = alloca ptr, align 4
  %"control value 6.111" = alloca ptr, align 4
  %"control value 6.112" = alloca ptr, align 4
  %"control value 6.113" = alloca ptr, align 4
  %"control value 6.114" = alloca i8, align 1
  %"control value 6.115" = alloca ptr, align 4
  %"control value 6.116" = alloca ptr, align 4
  %"control value 6.117" = alloca ptr, align 4
  %"control value 6.118" = alloca ptr, align 4
  %"control value 6.119" = alloca i32, align 4
  %"control value 6.120" = alloca ptr, align 4
  %"control value 6.121" = alloca ptr, align 4
  %"control value 6.122" = alloca ptr, align 4
  %"control value 6.123" = alloca ptr, align 4
  %"control value 6.124" = alloca i64, align 8
  %"control value 6.125" = alloca ptr, align 4
  %"control value 6.126" = alloca ptr, align 4
  %"control value 6.127" = alloca ptr, align 4
  %"control value 6.128" = alloca ptr, align 4
  %"control value 6.129" = alloca i32, align 4
  %"control value 6.130" = alloca i64, align 8
  %"control value 6.131" = alloca i8, align 1
  %"control value 6.132" = alloca ptr, align 4
  %"control value 6.133" = alloca i64, align 8
  %"control value 6.134" = alloca i64, align 8
  %"control value 6.135" = alloca i64, align 8
  %"control value 6.136" = alloca ptr, align 4
  %"control value 6.137" = alloca i64, align 8
  %"control value 6.138" = alloca i32, align 4
  %"control value 6.139" = alloca i32, align 4
  %"control value 6.140" = alloca i32, align 4
  %"control value 6.141" = alloca i64, align 8
  %"control value 6.142" = alloca i8, align 1
  %"control value 6.143" = alloca i64, align 8
  %"control value 6.144" = alloca i32, align 4
  %"control value 6.145" = alloca i32, align 4
  %"control value 6.146" = alloca i32, align 4
  %"control value 6.147" = alloca i32, align 4
  %"control value 6.148" = alloca i64, align 8
  %"control value 6.149" = alloca i8, align 1
  %"control value 6.150" = alloca ptr, align 4
  %"control value 6.151" = alloca [24 x i8], align 8
  %"control value 6.152" = alloca ptr, align 4
  %"control value 6.153" = alloca ptr, align 4
  %"control value 6.154" = alloca ptr, align 4
  %"control value 6.155" = alloca ptr, align 4
  %"control value 6.156" = alloca ptr, align 4
  %"control value 6.157" = alloca ptr, align 4
  %"control value 6.158" = alloca i8, align 1
  %"control value 6.159" = alloca ptr, align 4
  %"control value 6.160" = alloca ptr, align 4
  %"control value 6.161" = alloca ptr, align 4
  %"control value 6.162" = alloca ptr, align 4
  %"control value 6.163" = alloca i32, align 4
  %"control value 6.164" = alloca ptr, align 4
  %"control value 6.165" = alloca ptr, align 4
  %"control value 6.166" = alloca ptr, align 4
  %"control value 6.167" = alloca ptr, align 4
  %"control value 6.168" = alloca i64, align 8
  %"control value 6.169" = alloca ptr, align 4
  %"control value 6.170" = alloca ptr, align 4
  %"control value 6.171" = alloca ptr, align 4
  %"control value 6.172" = alloca ptr, align 4
  %"control value 6.173" = alloca i32, align 4
  %"control value 6.174" = alloca ptr, align 4
  %"control value 6.175" = alloca ptr, align 4
  %"control value 6.176" = alloca ptr, align 4
  %"control value 6.177" = alloca ptr, align 4
  %"control value 6.178" = alloca ptr, align 4
  %"control value 6.179" = alloca i8, align 1
  %"control value 6.180" = alloca ptr, align 4
  %"control value 6.181" = alloca ptr, align 4
  %"control value 6.182" = alloca ptr, align 4
  %"control value 6.183" = alloca ptr, align 4
  %"control value 6.184" = alloca i32, align 4
  %"control value 6.185" = alloca ptr, align 4
  %"control value 6.186" = alloca ptr, align 4
  %"control value 6.187" = alloca ptr, align 4
  %"control value 6.188" = alloca ptr, align 4
  %"control value 6.189" = alloca i64, align 8
  %"control value 6.190" = alloca ptr, align 4
  %"control value 6.191" = alloca ptr, align 4
  %"control value 6.192" = alloca ptr, align 4
  %"control value 6.193" = alloca ptr, align 4
  %"control value 6.194" = alloca i32, align 4
  %"control value 6.195" = alloca i64, align 8
  %"control value 6.196" = alloca i64, align 8
  %"control value 6.197" = alloca i8, align 1
  %"control value 6.198" = alloca i8, align 1
  %"control value 6.199" = alloca ptr, align 4
  %"control value 6.200" = alloca i64, align 8
  %"control value 6.201" = alloca i32, align 4
  %"control value 6.202" = alloca i32, align 4
  %"control value 6.203" = alloca i64, align 8
  %"control value 6.204" = alloca i8, align 1
  %"control value 6.205" = alloca i64, align 8
  %"control value 6.206" = alloca i32, align 4
  %"control value 6.207" = alloca ptr, align 4
  %"control value 6.208" = alloca i32, align 4
  %"control value 6.209" = alloca i32, align 4
  %"control value 6.210" = alloca [24 x i8], align 8
  %"control value 6.211" = alloca ptr, align 4
  %"control value 6.212" = alloca ptr, align 4
  %"control value 6.213" = alloca ptr, align 4
  %"control value 6.214" = alloca ptr, align 4
  %"control value 6.215" = alloca ptr, align 4
  %"control value 6.216" = alloca ptr, align 4
  %"control value 6.217" = alloca i8, align 1
  %"control value 6.218" = alloca ptr, align 4
  %"control value 6.219" = alloca ptr, align 4
  %"control value 6.220" = alloca ptr, align 4
  %"control value 6.221" = alloca ptr, align 4
  %"control value 6.222" = alloca i32, align 4
  %"control value 6.223" = alloca ptr, align 4
  %"control value 6.224" = alloca ptr, align 4
  %"control value 6.225" = alloca ptr, align 4
  %"control value 6.226" = alloca ptr, align 4
  %"control value 6.227" = alloca i64, align 8
  %"control value 6.228" = alloca ptr, align 4
  %"control value 6.229" = alloca ptr, align 4
  %"control value 6.230" = alloca ptr, align 4
  %"control value 6.231" = alloca ptr, align 4
  %"control value 6.232" = alloca i32, align 4
  %"control value 6.233" = alloca ptr, align 4
  %"control value 6.234" = alloca ptr, align 4
  %"control value 6.235" = alloca ptr, align 4
  %"control value 6.236" = alloca ptr, align 4
  %"control value 6.237" = alloca ptr, align 4
  %"control value 6.238" = alloca i8, align 1
  %"control value 6.239" = alloca ptr, align 4
  %"control value 6.240" = alloca ptr, align 4
  %"control value 6.241" = alloca ptr, align 4
  %"control value 6.242" = alloca ptr, align 4
  %"control value 6.243" = alloca i32, align 4
  %"control value 6.244" = alloca ptr, align 4
  %"control value 6.245" = alloca ptr, align 4
  %"control value 6.246" = alloca ptr, align 4
  %"control value 6.247" = alloca ptr, align 4
  %"control value 6.248" = alloca i64, align 8
  %"control value 6.249" = alloca ptr, align 4
  %"control value 6.250" = alloca ptr, align 4
  %"control value 6.251" = alloca ptr, align 4
  %"control value 6.252" = alloca ptr, align 4
  %"control value 6.253" = alloca i32, align 4
  store i64 %0, ptr %raw, align 1
  store ptr %1, ptr %"aggregate value 6.0", align 1
  store ptr %2, ptr %"aggregate value 6.1", align 1
  store ptr %layout, ptr %"control value 6.0", align 1
  %3 = load ptr, ptr %"aggregate value 6.0", align 1
  store ptr %3, ptr %"control value 6.2", align 1
  store ptr %"control value 6.1", ptr %"control value 6.3", align 1
  %4 = load ptr, ptr %"control value 6.2", align 1
  store ptr %4, ptr %"control value 6.4", align 1
  %5 = load ptr, ptr %"control value 6.3", align 1
  store ptr %5, ptr %"control value 6.5", align 1
  %6 = load ptr, ptr %"control value 6.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 6.6", align 1
  %8 = load ptr, ptr %"control value 6.4", align 1
  store ptr %8, ptr %"control value 6.7", align 1
  %9 = load ptr, ptr %"control value 6.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 6.8", align 1
  %11 = load ptr, ptr %"control value 6.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 6.9", align 1
  %13 = load ptr, ptr %"control value 6.6", align 1
  %14 = load i32, ptr %"control value 6.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 6.3", align 1
  store ptr %15, ptr %"control value 6.10", align 1
  %16 = load ptr, ptr %"control value 6.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 6.11", align 1
  %18 = load ptr, ptr %"control value 6.4", align 1
  store ptr %18, ptr %"control value 6.12", align 1
  %19 = load ptr, ptr %"control value 6.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 6.13", align 1
  %21 = load ptr, ptr %"control value 6.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 6.14", align 1
  %23 = load ptr, ptr %"control value 6.11", align 1
  %24 = load i32, ptr %"control value 6.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 6.3", align 1
  store ptr %25, ptr %"control value 6.15", align 1
  %26 = load ptr, ptr %"control value 6.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 6.16", align 1
  %28 = load ptr, ptr %"control value 6.4", align 1
  store ptr %28, ptr %"control value 6.17", align 1
  %29 = load ptr, ptr %"control value 6.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 6.18", align 1
  %31 = load ptr, ptr %"control value 6.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 6.19", align 1
  %33 = load ptr, ptr %"control value 6.16", align 1
  %34 = load i64, ptr %"control value 6.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 6.3", align 1
  store ptr %35, ptr %"control value 6.20", align 1
  %36 = load ptr, ptr %"control value 6.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 6.21", align 1
  %38 = load ptr, ptr %"control value 6.4", align 1
  store ptr %38, ptr %"control value 6.22", align 1
  %39 = load ptr, ptr %"control value 6.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 6.23", align 1
  %41 = load ptr, ptr %"control value 6.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 6.24", align 1
  %43 = load ptr, ptr %"control value 6.21", align 1
  %44 = load i64, ptr %"control value 6.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 6.0", align 1
  store ptr %45, ptr %"control value 6.25", align 1
  store ptr %"control value 6.1", ptr %"control value 6.26", align 1
  %46 = load ptr, ptr %"control value 6.25", align 1
  store ptr %46, ptr %"control value 6.27", align 1
  %47 = load ptr, ptr %"control value 6.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 6.28", align 1
  %49 = load ptr, ptr %"control value 6.26", align 1
  store ptr %49, ptr %"control value 6.29", align 1
  %50 = load ptr, ptr %"control value 6.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 6.30", align 1
  %52 = load ptr, ptr %"control value 6.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 6.31", align 1
  %54 = load ptr, ptr %"control value 6.28", align 1
  %55 = load i32, ptr %"control value 6.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 6.25", align 1
  store ptr %56, ptr %"control value 6.32", align 1
  %57 = load ptr, ptr %"control value 6.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 6.33", align 1
  %59 = load ptr, ptr %"control value 6.26", align 1
  store ptr %59, ptr %"control value 6.34", align 1
  %60 = load ptr, ptr %"control value 6.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 6.35", align 1
  %62 = load ptr, ptr %"control value 6.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 6.36", align 1
  %64 = load ptr, ptr %"control value 6.33", align 1
  %65 = load i32, ptr %"control value 6.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 6.25", align 1
  store ptr %66, ptr %"control value 6.37", align 1
  %67 = load ptr, ptr %"control value 6.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 6.38", align 1
  %69 = load ptr, ptr %"control value 6.26", align 1
  store ptr %69, ptr %"control value 6.39", align 1
  %70 = load ptr, ptr %"control value 6.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 6.40", align 1
  %72 = load ptr, ptr %"control value 6.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 6.41", align 1
  %74 = load ptr, ptr %"control value 6.38", align 1
  %75 = load i64, ptr %"control value 6.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 6.25", align 1
  store ptr %76, ptr %"control value 6.42", align 1
  %77 = load ptr, ptr %"control value 6.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 6.43", align 1
  %79 = load ptr, ptr %"control value 6.26", align 1
  store ptr %79, ptr %"control value 6.44", align 1
  %80 = load ptr, ptr %"control value 6.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 6.45", align 1
  %82 = load ptr, ptr %"control value 6.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 6.46", align 1
  %84 = load ptr, ptr %"control value 6.43", align 1
  %85 = load i64, ptr %"control value 6.46", align 1
  store i64 %85, ptr %84, align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %entry
  store i64 1, ptr %"control value 6.47", align 1
  %86 = getelementptr i8, ptr %layout, i32 0
  %87 = load i32, ptr %86, align 1
  store i32 %87, ptr %"control value 6.48", align 1
  %88 = load i32, ptr %"control value 6.48", align 1
  %89 = and i32 %88, 63
  store i32 %89, ptr %"control value 6.49", align 1
  %90 = load i32, ptr %"control value 6.49", align 1
  store i32 %90, ptr %"control value 6.50", align 1
  %91 = load i64, ptr %"control value 6.47", align 1
  store i64 %91, ptr %"control value 6.51", align 1
  br label %loop

error:                                            ; preds = %entry
  call void @tower_trap(ptr @1, i32 21859)
  unreachable

loop:                                             ; preds = %if.end, %valid
  %92 = load i32, ptr %"control value 6.50", align 1
  %93 = icmp eq i32 %92, 0
  %94 = zext i1 %93 to i8
  store i8 %94, ptr %"control value 6.52", align 1
  %95 = load i8, ptr %"control value 6.52", align 1
  %96 = icmp ne i8 %95, 0
  br i1 %96, label %if.body, label %if.else

loop.end:                                         ; preds = %if.body
  %97 = load i64, ptr %"control value 6.51", align 1
  store i64 %97, ptr %hidden, align 1
  %98 = load i64, ptr %raw, align 1
  store i64 %98, ptr %"control value 6.55", align 1
  %99 = load i64, ptr %hidden, align 1
  store i64 %99, ptr %"control value 6.56", align 1
  %100 = load i64, ptr %"control value 6.56", align 1
  %101 = sub i64 %100, 1
  store i64 %101, ptr %"control value 6.57", align 1
  %102 = load i64, ptr %"control value 6.55", align 1
  %103 = load i64, ptr %"control value 6.57", align 1
  %104 = and i64 %102, %103
  store i64 %104, ptr %"control value 6.58", align 1
  %105 = load i64, ptr %"control value 6.58", align 1
  store i64 %105, ptr %fraction, align 1
  %106 = load i64, ptr %raw, align 1
  store i64 %106, ptr %"control value 6.59", align 1
  %107 = getelementptr i8, ptr %layout, i32 16
  %108 = load i64, ptr %107, align 1
  store i64 %108, ptr %"control value 6.60", align 1
  %109 = load i64, ptr %"control value 6.59", align 1
  %110 = load i64, ptr %"control value 6.60", align 1
  %111 = and i64 %109, %110
  store i64 %111, ptr %"control value 6.61", align 1
  %112 = load i64, ptr %"control value 6.61", align 1
  store i64 %112, ptr %exponent, align 1
  store ptr %result, ptr %"control value 6.62", align 1
  %113 = load ptr, ptr %"control value 6.62", align 1
  store ptr %113, ptr %"control value 6.63", align 1
  %114 = load ptr, ptr %"control value 6.63", align 1
  %115 = getelementptr i8, ptr %114, i32 0
  store ptr %115, ptr %"control value 6.64", align 1
  %116 = load i64, ptr %raw, align 1
  store i64 %116, ptr %"control value 6.65", align 1
  %117 = getelementptr i8, ptr %layout, i32 8
  %118 = load i64, ptr %117, align 1
  store i64 %118, ptr %"control value 6.66", align 1
  %119 = load i64, ptr %"control value 6.65", align 1
  %120 = load i64, ptr %"control value 6.66", align 1
  %121 = and i64 %119, %120
  store i64 %121, ptr %"control value 6.67", align 1
  %122 = load i64, ptr %"control value 6.67", align 1
  %123 = icmp ne i64 %122, 0
  %124 = zext i1 %123 to i8
  store i8 %124, ptr %"control value 6.68", align 1
  %125 = load ptr, ptr %"control value 6.64", align 1
  %126 = load i8, ptr %"control value 6.68", align 1
  store i8 %126, ptr %125, align 1
  %127 = load ptr, ptr %"control value 6.62", align 1
  store ptr %127, ptr %"control value 6.69", align 1
  %128 = load ptr, ptr %"control value 6.69", align 1
  %129 = getelementptr i8, ptr %128, i32 4
  store ptr %129, ptr %"control value 6.70", align 1
  %130 = load ptr, ptr %"control value 6.70", align 1
  store i32 1, ptr %130, align 1
  %131 = load ptr, ptr %"control value 6.62", align 1
  store ptr %131, ptr %"control value 6.71", align 1
  %132 = load ptr, ptr %"control value 6.71", align 1
  %133 = getelementptr i8, ptr %132, i32 8
  store ptr %133, ptr %"control value 6.72", align 1
  %134 = load i64, ptr %fraction, align 1
  store i64 %134, ptr %"control value 6.73", align 1
  %135 = load ptr, ptr %"control value 6.72", align 1
  %136 = load i64, ptr %"control value 6.73", align 1
  store i64 %136, ptr %135, align 1
  %137 = load ptr, ptr %"control value 6.62", align 1
  store ptr %137, ptr %"control value 6.74", align 1
  %138 = load ptr, ptr %"control value 6.74", align 1
  %139 = getelementptr i8, ptr %138, i32 16
  store ptr %139, ptr %"control value 6.75", align 1
  %140 = getelementptr i8, ptr %layout, i32 4
  %141 = load i32, ptr %140, align 1
  store i32 %141, ptr %"control value 6.76", align 1
  %142 = load i32, ptr %"control value 6.76", align 1
  %143 = sub i32 1, %142
  store i32 %143, ptr %"control value 6.77", align 1
  %144 = load ptr, ptr %"control value 6.75", align 1
  %145 = load i32, ptr %"control value 6.77", align 1
  store i32 %145, ptr %144, align 1
  %146 = load i64, ptr %exponent, align 1
  store i64 %146, ptr %"control value 6.78", align 1
  %147 = getelementptr i8, ptr %layout, i32 16
  %148 = load i64, ptr %147, align 1
  store i64 %148, ptr %"control value 6.79", align 1
  %149 = load i64, ptr %"control value 6.78", align 1
  %150 = load i64, ptr %"control value 6.79", align 1
  %151 = icmp eq i64 %149, %150
  %152 = zext i1 %151 to i8
  store i8 %152, ptr %"control value 6.80", align 1
  %153 = load i8, ptr %"control value 6.80", align 1
  %154 = icmp ne i8 %153, 0
  br i1 %154, label %if.body1, label %if.else2

if.body:                                          ; preds = %loop
  br label %loop.end

if.else:                                          ; preds = %loop
  br label %if.end

if.end:                                           ; preds = %if.else
  %155 = load i64, ptr %"control value 6.51", align 1
  %156 = mul i64 %155, 2
  store i64 %156, ptr %"control value 6.53", align 1
  %157 = load i64, ptr %"control value 6.53", align 1
  store i64 %157, ptr %"control value 6.51", align 1
  %158 = load i32, ptr %"control value 6.50", align 1
  %159 = sub i32 %158, 1
  store i32 %159, ptr %"control value 6.54", align 1
  %160 = load i32, ptr %"control value 6.54", align 1
  store i32 %160, ptr %"control value 6.50", align 1
  br label %loop

if.body1:                                         ; preds = %loop.end
  %161 = getelementptr i8, ptr %result, i32 4
  store ptr %161, ptr %"control value 6.81", align 1
  %162 = load i64, ptr %fraction, align 1
  store i64 %162, ptr %"control value 6.82", align 1
  %163 = load i64, ptr %"control value 6.82", align 1
  %164 = icmp eq i64 %163, 0
  %165 = zext i1 %164 to i8
  store i8 %165, ptr %"control value 6.83", align 1
  store i32 0, ptr %"control value 6.84", align 1
  %166 = load i32, ptr %"control value 6.84", align 1
  %167 = zext i32 %166 to i64
  %168 = icmp ule i64 %167, 4294967295
  %169 = and i1 true, %168
  br i1 %169, label %valid4, label %error5

if.else2:                                         ; preds = %loop.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %170 = load i64, ptr %exponent, align 1
  store i64 %170, ptr %"control value 6.130", align 1
  %171 = load i64, ptr %"control value 6.130", align 1
  %172 = icmp ne i64 %171, 0
  %173 = zext i1 %172 to i8
  store i8 %173, ptr %"control value 6.131", align 1
  %174 = load i8, ptr %"control value 6.131", align 1
  %175 = icmp ne i8 %174, 0
  br i1 %175, label %if.body9, label %if.else10

valid4:                                           ; preds = %if.body1
  store i32 %166, ptr %"control value 6.85", align 1
  %176 = load i8, ptr %"control value 6.83", align 1
  %177 = icmp ne i8 %176, 0
  br i1 %177, label %if.body6, label %if.else7

error5:                                           ; preds = %if.body1
  call void @tower_trap(ptr @2, i32 22186)
  unreachable

if.body6:                                         ; preds = %valid4
  store i32 2, ptr %"control value 6.85", align 1
  br label %if.end8

if.else7:                                         ; preds = %valid4
  store i32 3, ptr %"control value 6.85", align 1
  br label %if.end8

if.end8:                                          ; preds = %if.else7, %if.body6
  %178 = load ptr, ptr %"control value 6.81", align 1
  %179 = load i32, ptr %"control value 6.85", align 1
  store i32 %179, ptr %178, align 1
  store ptr %"control value 6.86", ptr %"control value 6.87", align 1
  store ptr %result, ptr %"control value 6.88", align 1
  %180 = load ptr, ptr %"control value 6.87", align 1
  store ptr %180, ptr %"control value 6.89", align 1
  %181 = load ptr, ptr %"control value 6.89", align 1
  %182 = getelementptr i8, ptr %181, i32 0
  store ptr %182, ptr %"control value 6.90", align 1
  %183 = load ptr, ptr %"control value 6.88", align 1
  store ptr %183, ptr %"control value 6.91", align 1
  %184 = load ptr, ptr %"control value 6.91", align 1
  %185 = getelementptr i8, ptr %184, i32 0
  store ptr %185, ptr %"control value 6.92", align 1
  %186 = load ptr, ptr %"control value 6.92", align 1
  %187 = load i8, ptr %186, align 1
  store i8 %187, ptr %"control value 6.93", align 1
  %188 = load ptr, ptr %"control value 6.90", align 1
  %189 = load i8, ptr %"control value 6.93", align 1
  store i8 %189, ptr %188, align 1
  %190 = load ptr, ptr %"control value 6.87", align 1
  store ptr %190, ptr %"control value 6.94", align 1
  %191 = load ptr, ptr %"control value 6.94", align 1
  %192 = getelementptr i8, ptr %191, i32 4
  store ptr %192, ptr %"control value 6.95", align 1
  %193 = load ptr, ptr %"control value 6.88", align 1
  store ptr %193, ptr %"control value 6.96", align 1
  %194 = load ptr, ptr %"control value 6.96", align 1
  %195 = getelementptr i8, ptr %194, i32 4
  store ptr %195, ptr %"control value 6.97", align 1
  %196 = load ptr, ptr %"control value 6.97", align 1
  %197 = load i32, ptr %196, align 1
  store i32 %197, ptr %"control value 6.98", align 1
  %198 = load ptr, ptr %"control value 6.95", align 1
  %199 = load i32, ptr %"control value 6.98", align 1
  store i32 %199, ptr %198, align 1
  %200 = load ptr, ptr %"control value 6.87", align 1
  store ptr %200, ptr %"control value 6.99", align 1
  %201 = load ptr, ptr %"control value 6.99", align 1
  %202 = getelementptr i8, ptr %201, i32 8
  store ptr %202, ptr %"control value 6.100", align 1
  %203 = load ptr, ptr %"control value 6.88", align 1
  store ptr %203, ptr %"control value 6.101", align 1
  %204 = load ptr, ptr %"control value 6.101", align 1
  %205 = getelementptr i8, ptr %204, i32 8
  store ptr %205, ptr %"control value 6.102", align 1
  %206 = load ptr, ptr %"control value 6.102", align 1
  %207 = load i64, ptr %206, align 1
  store i64 %207, ptr %"control value 6.103", align 1
  %208 = load ptr, ptr %"control value 6.100", align 1
  %209 = load i64, ptr %"control value 6.103", align 1
  store i64 %209, ptr %208, align 1
  %210 = load ptr, ptr %"control value 6.87", align 1
  store ptr %210, ptr %"control value 6.104", align 1
  %211 = load ptr, ptr %"control value 6.104", align 1
  %212 = getelementptr i8, ptr %211, i32 16
  store ptr %212, ptr %"control value 6.105", align 1
  %213 = load ptr, ptr %"control value 6.88", align 1
  store ptr %213, ptr %"control value 6.106", align 1
  %214 = load ptr, ptr %"control value 6.106", align 1
  %215 = getelementptr i8, ptr %214, i32 16
  store ptr %215, ptr %"control value 6.107", align 1
  %216 = load ptr, ptr %"control value 6.107", align 1
  %217 = load i32, ptr %216, align 1
  store i32 %217, ptr %"control value 6.108", align 1
  %218 = load ptr, ptr %"control value 6.105", align 1
  %219 = load i32, ptr %"control value 6.108", align 1
  store i32 %219, ptr %218, align 1
  store ptr %"control value 6.86", ptr %"control value 6.109", align 1
  %220 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %220, ptr %"control value 6.110", align 1
  %221 = load ptr, ptr %"control value 6.110", align 1
  %222 = getelementptr i8, ptr %221, i32 0
  store ptr %222, ptr %"control value 6.111", align 1
  %223 = load ptr, ptr %"control value 6.109", align 1
  store ptr %223, ptr %"control value 6.112", align 1
  %224 = load ptr, ptr %"control value 6.112", align 1
  %225 = getelementptr i8, ptr %224, i32 0
  store ptr %225, ptr %"control value 6.113", align 1
  %226 = load ptr, ptr %"control value 6.113", align 1
  %227 = load i8, ptr %226, align 1
  store i8 %227, ptr %"control value 6.114", align 1
  %228 = load ptr, ptr %"control value 6.111", align 1
  %229 = load i8, ptr %"control value 6.114", align 1
  store i8 %229, ptr %228, align 1
  %230 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %230, ptr %"control value 6.115", align 1
  %231 = load ptr, ptr %"control value 6.115", align 1
  %232 = getelementptr i8, ptr %231, i32 4
  store ptr %232, ptr %"control value 6.116", align 1
  %233 = load ptr, ptr %"control value 6.109", align 1
  store ptr %233, ptr %"control value 6.117", align 1
  %234 = load ptr, ptr %"control value 6.117", align 1
  %235 = getelementptr i8, ptr %234, i32 4
  store ptr %235, ptr %"control value 6.118", align 1
  %236 = load ptr, ptr %"control value 6.118", align 1
  %237 = load i32, ptr %236, align 1
  store i32 %237, ptr %"control value 6.119", align 1
  %238 = load ptr, ptr %"control value 6.116", align 1
  %239 = load i32, ptr %"control value 6.119", align 1
  store i32 %239, ptr %238, align 1
  %240 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %240, ptr %"control value 6.120", align 1
  %241 = load ptr, ptr %"control value 6.120", align 1
  %242 = getelementptr i8, ptr %241, i32 8
  store ptr %242, ptr %"control value 6.121", align 1
  %243 = load ptr, ptr %"control value 6.109", align 1
  store ptr %243, ptr %"control value 6.122", align 1
  %244 = load ptr, ptr %"control value 6.122", align 1
  %245 = getelementptr i8, ptr %244, i32 8
  store ptr %245, ptr %"control value 6.123", align 1
  %246 = load ptr, ptr %"control value 6.123", align 1
  %247 = load i64, ptr %246, align 1
  store i64 %247, ptr %"control value 6.124", align 1
  %248 = load ptr, ptr %"control value 6.121", align 1
  %249 = load i64, ptr %"control value 6.124", align 1
  store i64 %249, ptr %248, align 1
  %250 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %250, ptr %"control value 6.125", align 1
  %251 = load ptr, ptr %"control value 6.125", align 1
  %252 = getelementptr i8, ptr %251, i32 16
  store ptr %252, ptr %"control value 6.126", align 1
  %253 = load ptr, ptr %"control value 6.109", align 1
  store ptr %253, ptr %"control value 6.127", align 1
  %254 = load ptr, ptr %"control value 6.127", align 1
  %255 = getelementptr i8, ptr %254, i32 16
  store ptr %255, ptr %"control value 6.128", align 1
  %256 = load ptr, ptr %"control value 6.128", align 1
  %257 = load i32, ptr %256, align 1
  store i32 %257, ptr %"control value 6.129", align 1
  %258 = load ptr, ptr %"control value 6.126", align 1
  %259 = load i32, ptr %"control value 6.129", align 1
  store i32 %259, ptr %258, align 1
  ret void

if.body9:                                         ; preds = %if.end3
  %260 = getelementptr i8, ptr %result, i32 8
  store ptr %260, ptr %"control value 6.132", align 1
  %261 = load ptr, ptr %"control value 6.132", align 1
  %262 = load i64, ptr %261, align 1
  store i64 %262, ptr %"control value 6.133", align 1
  %263 = load i64, ptr %hidden, align 1
  store i64 %263, ptr %"control value 6.134", align 1
  %264 = load i64, ptr %"control value 6.133", align 1
  %265 = load i64, ptr %"control value 6.134", align 1
  %266 = or i64 %264, %265
  store i64 %266, ptr %"control value 6.135", align 1
  %267 = load ptr, ptr %"control value 6.132", align 1
  %268 = load i64, ptr %"control value 6.135", align 1
  store i64 %268, ptr %267, align 1
  %269 = getelementptr i8, ptr %result, i32 16
  store ptr %269, ptr %"control value 6.136", align 1
  %270 = load i64, ptr %exponent, align 1
  store i64 %270, ptr %"control value 6.137", align 1
  %271 = getelementptr i8, ptr %layout, i32 0
  %272 = load i32, ptr %271, align 1
  store i32 %272, ptr %"control value 6.138", align 1
  %273 = load i32, ptr %"control value 6.138", align 1
  %274 = and i32 %273, 63
  store i32 %274, ptr %"control value 6.139", align 1
  %275 = load i32, ptr %"control value 6.139", align 1
  store i32 %275, ptr %"control value 6.140", align 1
  %276 = load i64, ptr %"control value 6.137", align 1
  store i64 %276, ptr %"control value 6.141", align 1
  br label %loop12

if.else10:                                        ; preds = %if.end3
  %277 = load i64, ptr %fraction, align 1
  store i64 %277, ptr %"control value 6.148", align 1
  %278 = load i64, ptr %"control value 6.148", align 1
  %279 = icmp eq i64 %278, 0
  %280 = zext i1 %279 to i8
  store i8 %280, ptr %"control value 6.149", align 1
  %281 = load i8, ptr %"control value 6.149", align 1
  %282 = icmp ne i8 %281, 0
  br i1 %282, label %if.body21, label %if.else22

if.end11:                                         ; preds = %loop.end25, %valid19
  store ptr %"control value 6.210", ptr %"control value 6.211", align 1
  store ptr %result, ptr %"control value 6.212", align 1
  %283 = load ptr, ptr %"control value 6.211", align 1
  store ptr %283, ptr %"control value 6.213", align 1
  %284 = load ptr, ptr %"control value 6.213", align 1
  %285 = getelementptr i8, ptr %284, i32 0
  store ptr %285, ptr %"control value 6.214", align 1
  %286 = load ptr, ptr %"control value 6.212", align 1
  store ptr %286, ptr %"control value 6.215", align 1
  %287 = load ptr, ptr %"control value 6.215", align 1
  %288 = getelementptr i8, ptr %287, i32 0
  store ptr %288, ptr %"control value 6.216", align 1
  %289 = load ptr, ptr %"control value 6.216", align 1
  %290 = load i8, ptr %289, align 1
  store i8 %290, ptr %"control value 6.217", align 1
  %291 = load ptr, ptr %"control value 6.214", align 1
  %292 = load i8, ptr %"control value 6.217", align 1
  store i8 %292, ptr %291, align 1
  %293 = load ptr, ptr %"control value 6.211", align 1
  store ptr %293, ptr %"control value 6.218", align 1
  %294 = load ptr, ptr %"control value 6.218", align 1
  %295 = getelementptr i8, ptr %294, i32 4
  store ptr %295, ptr %"control value 6.219", align 1
  %296 = load ptr, ptr %"control value 6.212", align 1
  store ptr %296, ptr %"control value 6.220", align 1
  %297 = load ptr, ptr %"control value 6.220", align 1
  %298 = getelementptr i8, ptr %297, i32 4
  store ptr %298, ptr %"control value 6.221", align 1
  %299 = load ptr, ptr %"control value 6.221", align 1
  %300 = load i32, ptr %299, align 1
  store i32 %300, ptr %"control value 6.222", align 1
  %301 = load ptr, ptr %"control value 6.219", align 1
  %302 = load i32, ptr %"control value 6.222", align 1
  store i32 %302, ptr %301, align 1
  %303 = load ptr, ptr %"control value 6.211", align 1
  store ptr %303, ptr %"control value 6.223", align 1
  %304 = load ptr, ptr %"control value 6.223", align 1
  %305 = getelementptr i8, ptr %304, i32 8
  store ptr %305, ptr %"control value 6.224", align 1
  %306 = load ptr, ptr %"control value 6.212", align 1
  store ptr %306, ptr %"control value 6.225", align 1
  %307 = load ptr, ptr %"control value 6.225", align 1
  %308 = getelementptr i8, ptr %307, i32 8
  store ptr %308, ptr %"control value 6.226", align 1
  %309 = load ptr, ptr %"control value 6.226", align 1
  %310 = load i64, ptr %309, align 1
  store i64 %310, ptr %"control value 6.227", align 1
  %311 = load ptr, ptr %"control value 6.224", align 1
  %312 = load i64, ptr %"control value 6.227", align 1
  store i64 %312, ptr %311, align 1
  %313 = load ptr, ptr %"control value 6.211", align 1
  store ptr %313, ptr %"control value 6.228", align 1
  %314 = load ptr, ptr %"control value 6.228", align 1
  %315 = getelementptr i8, ptr %314, i32 16
  store ptr %315, ptr %"control value 6.229", align 1
  %316 = load ptr, ptr %"control value 6.212", align 1
  store ptr %316, ptr %"control value 6.230", align 1
  %317 = load ptr, ptr %"control value 6.230", align 1
  %318 = getelementptr i8, ptr %317, i32 16
  store ptr %318, ptr %"control value 6.231", align 1
  %319 = load ptr, ptr %"control value 6.231", align 1
  %320 = load i32, ptr %319, align 1
  store i32 %320, ptr %"control value 6.232", align 1
  %321 = load ptr, ptr %"control value 6.229", align 1
  %322 = load i32, ptr %"control value 6.232", align 1
  store i32 %322, ptr %321, align 1
  store ptr %"control value 6.210", ptr %"control value 6.233", align 1
  %323 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %323, ptr %"control value 6.234", align 1
  %324 = load ptr, ptr %"control value 6.234", align 1
  %325 = getelementptr i8, ptr %324, i32 0
  store ptr %325, ptr %"control value 6.235", align 1
  %326 = load ptr, ptr %"control value 6.233", align 1
  store ptr %326, ptr %"control value 6.236", align 1
  %327 = load ptr, ptr %"control value 6.236", align 1
  %328 = getelementptr i8, ptr %327, i32 0
  store ptr %328, ptr %"control value 6.237", align 1
  %329 = load ptr, ptr %"control value 6.237", align 1
  %330 = load i8, ptr %329, align 1
  store i8 %330, ptr %"control value 6.238", align 1
  %331 = load ptr, ptr %"control value 6.235", align 1
  %332 = load i8, ptr %"control value 6.238", align 1
  store i8 %332, ptr %331, align 1
  %333 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %333, ptr %"control value 6.239", align 1
  %334 = load ptr, ptr %"control value 6.239", align 1
  %335 = getelementptr i8, ptr %334, i32 4
  store ptr %335, ptr %"control value 6.240", align 1
  %336 = load ptr, ptr %"control value 6.233", align 1
  store ptr %336, ptr %"control value 6.241", align 1
  %337 = load ptr, ptr %"control value 6.241", align 1
  %338 = getelementptr i8, ptr %337, i32 4
  store ptr %338, ptr %"control value 6.242", align 1
  %339 = load ptr, ptr %"control value 6.242", align 1
  %340 = load i32, ptr %339, align 1
  store i32 %340, ptr %"control value 6.243", align 1
  %341 = load ptr, ptr %"control value 6.240", align 1
  %342 = load i32, ptr %"control value 6.243", align 1
  store i32 %342, ptr %341, align 1
  %343 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %343, ptr %"control value 6.244", align 1
  %344 = load ptr, ptr %"control value 6.244", align 1
  %345 = getelementptr i8, ptr %344, i32 8
  store ptr %345, ptr %"control value 6.245", align 1
  %346 = load ptr, ptr %"control value 6.233", align 1
  store ptr %346, ptr %"control value 6.246", align 1
  %347 = load ptr, ptr %"control value 6.246", align 1
  %348 = getelementptr i8, ptr %347, i32 8
  store ptr %348, ptr %"control value 6.247", align 1
  %349 = load ptr, ptr %"control value 6.247", align 1
  %350 = load i64, ptr %349, align 1
  store i64 %350, ptr %"control value 6.248", align 1
  %351 = load ptr, ptr %"control value 6.245", align 1
  %352 = load i64, ptr %"control value 6.248", align 1
  store i64 %352, ptr %351, align 1
  %353 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %353, ptr %"control value 6.249", align 1
  %354 = load ptr, ptr %"control value 6.249", align 1
  %355 = getelementptr i8, ptr %354, i32 16
  store ptr %355, ptr %"control value 6.250", align 1
  %356 = load ptr, ptr %"control value 6.233", align 1
  store ptr %356, ptr %"control value 6.251", align 1
  %357 = load ptr, ptr %"control value 6.251", align 1
  %358 = getelementptr i8, ptr %357, i32 16
  store ptr %358, ptr %"control value 6.252", align 1
  %359 = load ptr, ptr %"control value 6.252", align 1
  %360 = load i32, ptr %359, align 1
  store i32 %360, ptr %"control value 6.253", align 1
  %361 = load ptr, ptr %"control value 6.250", align 1
  %362 = load i32, ptr %"control value 6.253", align 1
  store i32 %362, ptr %361, align 1
  ret void

loop12:                                           ; preds = %valid17, %if.body9
  %363 = load i32, ptr %"control value 6.140", align 1
  %364 = icmp eq i32 %363, 0
  %365 = zext i1 %364 to i8
  store i8 %365, ptr %"control value 6.142", align 1
  %366 = load i8, ptr %"control value 6.142", align 1
  %367 = icmp ne i8 %366, 0
  br i1 %367, label %if.body14, label %if.else15

loop.end13:                                       ; preds = %if.body14
  %368 = load i64, ptr %"control value 6.141", align 1
  %369 = icmp ule i64 %368, 2147483647
  %370 = and i1 true, %369
  br i1 %370, label %valid19, label %error20

if.body14:                                        ; preds = %loop12
  br label %loop.end13

if.else15:                                        ; preds = %loop12
  br label %if.end16

if.end16:                                         ; preds = %if.else15
  %371 = load i64, ptr %"control value 6.141", align 1
  br i1 true, label %valid17, label %error18

valid17:                                          ; preds = %if.end16
  %372 = udiv i64 %371, 2
  store i64 %372, ptr %"control value 6.143", align 1
  %373 = load i64, ptr %"control value 6.143", align 1
  store i64 %373, ptr %"control value 6.141", align 1
  %374 = load i32, ptr %"control value 6.140", align 1
  %375 = sub i32 %374, 1
  store i32 %375, ptr %"control value 6.144", align 1
  %376 = load i32, ptr %"control value 6.144", align 1
  store i32 %376, ptr %"control value 6.140", align 1
  br label %loop12

error18:                                          ; preds = %if.end16
  call void @tower_trap(ptr @3, i32 22318)
  unreachable

valid19:                                          ; preds = %loop.end13
  %377 = trunc i64 %368 to i32
  store i32 %377, ptr %"control value 6.145", align 1
  %378 = getelementptr i8, ptr %layout, i32 4
  %379 = load i32, ptr %378, align 1
  store i32 %379, ptr %"control value 6.146", align 1
  %380 = load i32, ptr %"control value 6.145", align 1
  %381 = load i32, ptr %"control value 6.146", align 1
  %382 = sub i32 %380, %381
  store i32 %382, ptr %"control value 6.147", align 1
  %383 = load ptr, ptr %"control value 6.136", align 1
  %384 = load i32, ptr %"control value 6.147", align 1
  store i32 %384, ptr %383, align 1
  br label %if.end11

error20:                                          ; preds = %loop.end13
  call void @tower_trap(ptr @4, i32 22318)
  unreachable

if.body21:                                        ; preds = %if.else10
  %385 = getelementptr i8, ptr %result, i32 4
  store ptr %385, ptr %"control value 6.150", align 1
  %386 = load ptr, ptr %"control value 6.150", align 1
  store i32 0, ptr %386, align 1
  store ptr %"control value 6.151", ptr %"control value 6.152", align 1
  store ptr %result, ptr %"control value 6.153", align 1
  %387 = load ptr, ptr %"control value 6.152", align 1
  store ptr %387, ptr %"control value 6.154", align 1
  %388 = load ptr, ptr %"control value 6.154", align 1
  %389 = getelementptr i8, ptr %388, i32 0
  store ptr %389, ptr %"control value 6.155", align 1
  %390 = load ptr, ptr %"control value 6.153", align 1
  store ptr %390, ptr %"control value 6.156", align 1
  %391 = load ptr, ptr %"control value 6.156", align 1
  %392 = getelementptr i8, ptr %391, i32 0
  store ptr %392, ptr %"control value 6.157", align 1
  %393 = load ptr, ptr %"control value 6.157", align 1
  %394 = load i8, ptr %393, align 1
  store i8 %394, ptr %"control value 6.158", align 1
  %395 = load ptr, ptr %"control value 6.155", align 1
  %396 = load i8, ptr %"control value 6.158", align 1
  store i8 %396, ptr %395, align 1
  %397 = load ptr, ptr %"control value 6.152", align 1
  store ptr %397, ptr %"control value 6.159", align 1
  %398 = load ptr, ptr %"control value 6.159", align 1
  %399 = getelementptr i8, ptr %398, i32 4
  store ptr %399, ptr %"control value 6.160", align 1
  %400 = load ptr, ptr %"control value 6.153", align 1
  store ptr %400, ptr %"control value 6.161", align 1
  %401 = load ptr, ptr %"control value 6.161", align 1
  %402 = getelementptr i8, ptr %401, i32 4
  store ptr %402, ptr %"control value 6.162", align 1
  %403 = load ptr, ptr %"control value 6.162", align 1
  %404 = load i32, ptr %403, align 1
  store i32 %404, ptr %"control value 6.163", align 1
  %405 = load ptr, ptr %"control value 6.160", align 1
  %406 = load i32, ptr %"control value 6.163", align 1
  store i32 %406, ptr %405, align 1
  %407 = load ptr, ptr %"control value 6.152", align 1
  store ptr %407, ptr %"control value 6.164", align 1
  %408 = load ptr, ptr %"control value 6.164", align 1
  %409 = getelementptr i8, ptr %408, i32 8
  store ptr %409, ptr %"control value 6.165", align 1
  %410 = load ptr, ptr %"control value 6.153", align 1
  store ptr %410, ptr %"control value 6.166", align 1
  %411 = load ptr, ptr %"control value 6.166", align 1
  %412 = getelementptr i8, ptr %411, i32 8
  store ptr %412, ptr %"control value 6.167", align 1
  %413 = load ptr, ptr %"control value 6.167", align 1
  %414 = load i64, ptr %413, align 1
  store i64 %414, ptr %"control value 6.168", align 1
  %415 = load ptr, ptr %"control value 6.165", align 1
  %416 = load i64, ptr %"control value 6.168", align 1
  store i64 %416, ptr %415, align 1
  %417 = load ptr, ptr %"control value 6.152", align 1
  store ptr %417, ptr %"control value 6.169", align 1
  %418 = load ptr, ptr %"control value 6.169", align 1
  %419 = getelementptr i8, ptr %418, i32 16
  store ptr %419, ptr %"control value 6.170", align 1
  %420 = load ptr, ptr %"control value 6.153", align 1
  store ptr %420, ptr %"control value 6.171", align 1
  %421 = load ptr, ptr %"control value 6.171", align 1
  %422 = getelementptr i8, ptr %421, i32 16
  store ptr %422, ptr %"control value 6.172", align 1
  %423 = load ptr, ptr %"control value 6.172", align 1
  %424 = load i32, ptr %423, align 1
  store i32 %424, ptr %"control value 6.173", align 1
  %425 = load ptr, ptr %"control value 6.170", align 1
  %426 = load i32, ptr %"control value 6.173", align 1
  store i32 %426, ptr %425, align 1
  store ptr %"control value 6.151", ptr %"control value 6.174", align 1
  %427 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %427, ptr %"control value 6.175", align 1
  %428 = load ptr, ptr %"control value 6.175", align 1
  %429 = getelementptr i8, ptr %428, i32 0
  store ptr %429, ptr %"control value 6.176", align 1
  %430 = load ptr, ptr %"control value 6.174", align 1
  store ptr %430, ptr %"control value 6.177", align 1
  %431 = load ptr, ptr %"control value 6.177", align 1
  %432 = getelementptr i8, ptr %431, i32 0
  store ptr %432, ptr %"control value 6.178", align 1
  %433 = load ptr, ptr %"control value 6.178", align 1
  %434 = load i8, ptr %433, align 1
  store i8 %434, ptr %"control value 6.179", align 1
  %435 = load ptr, ptr %"control value 6.176", align 1
  %436 = load i8, ptr %"control value 6.179", align 1
  store i8 %436, ptr %435, align 1
  %437 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %437, ptr %"control value 6.180", align 1
  %438 = load ptr, ptr %"control value 6.180", align 1
  %439 = getelementptr i8, ptr %438, i32 4
  store ptr %439, ptr %"control value 6.181", align 1
  %440 = load ptr, ptr %"control value 6.174", align 1
  store ptr %440, ptr %"control value 6.182", align 1
  %441 = load ptr, ptr %"control value 6.182", align 1
  %442 = getelementptr i8, ptr %441, i32 4
  store ptr %442, ptr %"control value 6.183", align 1
  %443 = load ptr, ptr %"control value 6.183", align 1
  %444 = load i32, ptr %443, align 1
  store i32 %444, ptr %"control value 6.184", align 1
  %445 = load ptr, ptr %"control value 6.181", align 1
  %446 = load i32, ptr %"control value 6.184", align 1
  store i32 %446, ptr %445, align 1
  %447 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %447, ptr %"control value 6.185", align 1
  %448 = load ptr, ptr %"control value 6.185", align 1
  %449 = getelementptr i8, ptr %448, i32 8
  store ptr %449, ptr %"control value 6.186", align 1
  %450 = load ptr, ptr %"control value 6.174", align 1
  store ptr %450, ptr %"control value 6.187", align 1
  %451 = load ptr, ptr %"control value 6.187", align 1
  %452 = getelementptr i8, ptr %451, i32 8
  store ptr %452, ptr %"control value 6.188", align 1
  %453 = load ptr, ptr %"control value 6.188", align 1
  %454 = load i64, ptr %453, align 1
  store i64 %454, ptr %"control value 6.189", align 1
  %455 = load ptr, ptr %"control value 6.186", align 1
  %456 = load i64, ptr %"control value 6.189", align 1
  store i64 %456, ptr %455, align 1
  %457 = load ptr, ptr %"aggregate value 6.1", align 1
  store ptr %457, ptr %"control value 6.190", align 1
  %458 = load ptr, ptr %"control value 6.190", align 1
  %459 = getelementptr i8, ptr %458, i32 16
  store ptr %459, ptr %"control value 6.191", align 1
  %460 = load ptr, ptr %"control value 6.174", align 1
  store ptr %460, ptr %"control value 6.192", align 1
  %461 = load ptr, ptr %"control value 6.192", align 1
  %462 = getelementptr i8, ptr %461, i32 16
  store ptr %462, ptr %"control value 6.193", align 1
  %463 = load ptr, ptr %"control value 6.193", align 1
  %464 = load i32, ptr %463, align 1
  store i32 %464, ptr %"control value 6.194", align 1
  %465 = load ptr, ptr %"control value 6.191", align 1
  %466 = load i32, ptr %"control value 6.194", align 1
  store i32 %466, ptr %465, align 1
  ret void

if.else22:                                        ; preds = %if.else10
  br label %if.end23

if.end23:                                         ; preds = %if.else22
  br label %loop24

loop24:                                           ; preds = %if.end28, %if.end23
  %467 = getelementptr i8, ptr %result, i32 8
  %468 = load i64, ptr %467, align 1
  store i64 %468, ptr %"control value 6.195", align 1
  %469 = load i64, ptr %hidden, align 1
  store i64 %469, ptr %"control value 6.196", align 1
  %470 = load i64, ptr %"control value 6.195", align 1
  %471 = load i64, ptr %"control value 6.196", align 1
  %472 = icmp ult i64 %470, %471
  %473 = zext i1 %472 to i8
  store i8 %473, ptr %"control value 6.197", align 1
  %474 = load i8, ptr %"control value 6.197", align 1
  store i8 %474, ptr %"control check 6.0", align 1
  %475 = load i8, ptr %"control check 6.0", align 1
  store i8 %475, ptr %"control value 6.198", align 1
  %476 = load i8, ptr %"control value 6.198", align 1
  %477 = icmp ne i8 %476, 0
  br i1 %477, label %if.body26, label %if.else27

loop.end25:                                       ; preds = %if.else27
  br label %if.end11

if.body26:                                        ; preds = %loop24
  %478 = getelementptr i8, ptr %result, i32 8
  store ptr %478, ptr %"control value 6.199", align 1
  %479 = load ptr, ptr %"control value 6.199", align 1
  %480 = load i64, ptr %479, align 1
  store i64 %480, ptr %"control value 6.200", align 1
  store i32 1, ptr %"control value 6.201", align 1
  %481 = load i32, ptr %"control value 6.201", align 1
  store i32 %481, ptr %"control value 6.202", align 1
  %482 = load i64, ptr %"control value 6.200", align 1
  store i64 %482, ptr %"control value 6.203", align 1
  br label %loop29

if.else27:                                        ; preds = %loop24
  br label %loop.end25

if.end28:                                         ; preds = %loop.end30
  br label %loop24

loop29:                                           ; preds = %if.end33, %if.body26
  %483 = load i32, ptr %"control value 6.202", align 1
  %484 = icmp eq i32 %483, 0
  %485 = zext i1 %484 to i8
  store i8 %485, ptr %"control value 6.204", align 1
  %486 = load i8, ptr %"control value 6.204", align 1
  %487 = icmp ne i8 %486, 0
  br i1 %487, label %if.body31, label %if.else32

loop.end30:                                       ; preds = %if.body31
  %488 = load ptr, ptr %"control value 6.199", align 1
  %489 = load i64, ptr %"control value 6.203", align 1
  store i64 %489, ptr %488, align 1
  %490 = getelementptr i8, ptr %result, i32 16
  store ptr %490, ptr %"control value 6.207", align 1
  %491 = load ptr, ptr %"control value 6.207", align 1
  %492 = load i32, ptr %491, align 1
  store i32 %492, ptr %"control value 6.208", align 1
  %493 = load i32, ptr %"control value 6.208", align 1
  %494 = sub i32 %493, 1
  store i32 %494, ptr %"control value 6.209", align 1
  %495 = load ptr, ptr %"control value 6.207", align 1
  %496 = load i32, ptr %"control value 6.209", align 1
  store i32 %496, ptr %495, align 1
  br label %if.end28

if.body31:                                        ; preds = %loop29
  br label %loop.end30

if.else32:                                        ; preds = %loop29
  br label %if.end33

if.end33:                                         ; preds = %if.else32
  %497 = load i64, ptr %"control value 6.203", align 1
  %498 = mul i64 %497, 2
  store i64 %498, ptr %"control value 6.205", align 1
  %499 = load i64, ptr %"control value 6.205", align 1
  store i64 %499, ptr %"control value 6.203", align 1
  %500 = load i32, ptr %"control value 6.202", align 1
  %501 = sub i32 %500, 1
  store i32 %501, ptr %"control value 6.206", align 1
  %502 = load i32, ptr %"control value 6.206", align 1
  store i32 %502, ptr %"control value 6.202", align 1
  br label %loop29
}

define internal i64 @tower.fn.float_shift_jam(i64 %0, i32 %1) {
entry:
  %value = alloca i64, align 8
  %count = alloca i32, align 4
  %lost = alloca i64, align 8
  %"control value 7.0" = alloca i32, align 4
  %"control value 7.1" = alloca i8, align 1
  %"control value 7.2" = alloca i64, align 8
  %"control value 7.3" = alloca i32, align 4
  %"control value 7.4" = alloca i32, align 4
  %"control value 7.5" = alloca i8, align 1
  %"control value 7.6" = alloca i64, align 8
  %"control value 7.7" = alloca i8, align 1
  %"control value 7.8" = alloca i64, align 8
  %"control value 7.9" = alloca i64, align 8
  %"control value 7.10" = alloca i64, align 8
  %"control value 7.11" = alloca i32, align 4
  %"control value 7.12" = alloca i32, align 4
  %"control value 7.13" = alloca i32, align 4
  %"control value 7.14" = alloca i64, align 8
  %"control value 7.15" = alloca i8, align 1
  %"control value 7.16" = alloca i64, align 8
  %"control value 7.17" = alloca i32, align 4
  %"control value 7.18" = alloca i64, align 8
  %"control value 7.19" = alloca i64, align 8
  %"control value 7.20" = alloca i64, align 8
  %"control value 7.21" = alloca i32, align 4
  %"control value 7.22" = alloca i32, align 4
  %"control value 7.23" = alloca i32, align 4
  %"control value 7.24" = alloca i64, align 8
  %"control value 7.25" = alloca i8, align 1
  %"control value 7.26" = alloca i64, align 8
  %"control value 7.27" = alloca i32, align 4
  %"control value 7.28" = alloca i64, align 8
  %"control value 7.29" = alloca i8, align 1
  %"control value 7.30" = alloca i64, align 8
  %"control value 7.31" = alloca i64, align 8
  store i64 %0, ptr %value, align 1
  store i32 %1, ptr %count, align 1
  %2 = load i32, ptr %count, align 1
  store i32 %2, ptr %"control value 7.0", align 1
  %3 = load i32, ptr %"control value 7.0", align 1
  %4 = icmp eq i32 %3, 0
  %5 = zext i1 %4 to i8
  store i8 %5, ptr %"control value 7.1", align 1
  %6 = load i8, ptr %"control value 7.1", align 1
  %7 = icmp ne i8 %6, 0
  br i1 %7, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %8 = load i64, ptr %value, align 1
  store i64 %8, ptr %"control value 7.2", align 1
  %9 = load i64, ptr %"control value 7.2", align 1
  ret i64 %9

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %10 = load i32, ptr %count, align 1
  store i32 %10, ptr %"control value 7.3", align 1
  store i32 64, ptr %"control value 7.4", align 1
  %11 = load i32, ptr %"control value 7.3", align 1
  %12 = load i32, ptr %"control value 7.4", align 1
  %13 = icmp uge i32 %11, %12
  %14 = zext i1 %13 to i8
  store i8 %14, ptr %"control value 7.5", align 1
  %15 = load i8, ptr %"control value 7.5", align 1
  %16 = icmp ne i8 %15, 0
  br i1 %16, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  %17 = load i64, ptr %value, align 1
  store i64 %17, ptr %"control value 7.6", align 1
  %18 = load i64, ptr %"control value 7.6", align 1
  %19 = icmp ne i64 %18, 0
  %20 = zext i1 %19 to i8
  store i8 %20, ptr %"control value 7.7", align 1
  %21 = load i8, ptr %"control value 7.7", align 1
  %22 = zext i8 %21 to i64
  %23 = icmp ule i64 %22, -1
  %24 = and i1 true, %23
  br i1 %24, label %valid, label %error

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %25 = load i64, ptr %value, align 1
  store i64 %25, ptr %"control value 7.9", align 1
  br i1 true, label %valid4, label %error5

valid:                                            ; preds = %if.body1
  %26 = zext i8 %21 to i64
  store i64 %26, ptr %"control value 7.8", align 1
  %27 = load i64, ptr %"control value 7.8", align 1
  ret i64 %27

error:                                            ; preds = %if.body1
  call void @tower_trap(ptr @5, i32 22924)
  unreachable

valid4:                                           ; preds = %if.end3
  store i64 1, ptr %"control value 7.10", align 1
  %28 = load i32, ptr %count, align 1
  store i32 %28, ptr %"control value 7.11", align 1
  %29 = load i32, ptr %"control value 7.11", align 1
  %30 = and i32 %29, 63
  store i32 %30, ptr %"control value 7.12", align 1
  %31 = load i32, ptr %"control value 7.12", align 1
  store i32 %31, ptr %"control value 7.13", align 1
  %32 = load i64, ptr %"control value 7.10", align 1
  store i64 %32, ptr %"control value 7.14", align 1
  br label %loop

error5:                                           ; preds = %if.end3
  call void @tower_trap(ptr @6, i32 22857)
  unreachable

loop:                                             ; preds = %if.end8, %valid4
  %33 = load i32, ptr %"control value 7.13", align 1
  %34 = icmp eq i32 %33, 0
  %35 = zext i1 %34 to i8
  store i8 %35, ptr %"control value 7.15", align 1
  %36 = load i8, ptr %"control value 7.15", align 1
  %37 = icmp ne i8 %36, 0
  br i1 %37, label %if.body6, label %if.else7

loop.end:                                         ; preds = %if.body6
  %38 = load i64, ptr %"control value 7.14", align 1
  %39 = sub i64 %38, 1
  store i64 %39, ptr %"control value 7.18", align 1
  %40 = load i64, ptr %"control value 7.9", align 1
  %41 = load i64, ptr %"control value 7.18", align 1
  %42 = and i64 %40, %41
  store i64 %42, ptr %"control value 7.19", align 1
  %43 = load i64, ptr %"control value 7.19", align 1
  store i64 %43, ptr %lost, align 1
  %44 = load i64, ptr %value, align 1
  store i64 %44, ptr %"control value 7.20", align 1
  %45 = load i32, ptr %count, align 1
  store i32 %45, ptr %"control value 7.21", align 1
  %46 = load i32, ptr %"control value 7.21", align 1
  %47 = and i32 %46, 63
  store i32 %47, ptr %"control value 7.22", align 1
  %48 = load i32, ptr %"control value 7.22", align 1
  store i32 %48, ptr %"control value 7.23", align 1
  %49 = load i64, ptr %"control value 7.20", align 1
  store i64 %49, ptr %"control value 7.24", align 1
  br label %loop9

if.body6:                                         ; preds = %loop
  br label %loop.end

if.else7:                                         ; preds = %loop
  br label %if.end8

if.end8:                                          ; preds = %if.else7
  %50 = load i64, ptr %"control value 7.14", align 1
  %51 = mul i64 %50, 2
  store i64 %51, ptr %"control value 7.16", align 1
  %52 = load i64, ptr %"control value 7.16", align 1
  store i64 %52, ptr %"control value 7.14", align 1
  %53 = load i32, ptr %"control value 7.13", align 1
  %54 = sub i32 %53, 1
  store i32 %54, ptr %"control value 7.17", align 1
  %55 = load i32, ptr %"control value 7.17", align 1
  store i32 %55, ptr %"control value 7.13", align 1
  br label %loop

loop9:                                            ; preds = %valid14, %loop.end
  %56 = load i32, ptr %"control value 7.23", align 1
  %57 = icmp eq i32 %56, 0
  %58 = zext i1 %57 to i8
  store i8 %58, ptr %"control value 7.25", align 1
  %59 = load i8, ptr %"control value 7.25", align 1
  %60 = icmp ne i8 %59, 0
  br i1 %60, label %if.body11, label %if.else12

loop.end10:                                       ; preds = %if.body11
  %61 = load i64, ptr %lost, align 1
  store i64 %61, ptr %"control value 7.28", align 1
  %62 = load i64, ptr %"control value 7.28", align 1
  %63 = icmp ne i64 %62, 0
  %64 = zext i1 %63 to i8
  store i8 %64, ptr %"control value 7.29", align 1
  %65 = load i8, ptr %"control value 7.29", align 1
  %66 = zext i8 %65 to i64
  %67 = icmp ule i64 %66, -1
  %68 = and i1 true, %67
  br i1 %68, label %valid16, label %error17

if.body11:                                        ; preds = %loop9
  br label %loop.end10

if.else12:                                        ; preds = %loop9
  br label %if.end13

if.end13:                                         ; preds = %if.else12
  %69 = load i64, ptr %"control value 7.24", align 1
  br i1 true, label %valid14, label %error15

valid14:                                          ; preds = %if.end13
  %70 = udiv i64 %69, 2
  store i64 %70, ptr %"control value 7.26", align 1
  %71 = load i64, ptr %"control value 7.26", align 1
  store i64 %71, ptr %"control value 7.24", align 1
  %72 = load i32, ptr %"control value 7.23", align 1
  %73 = sub i32 %72, 1
  store i32 %73, ptr %"control value 7.27", align 1
  %74 = load i32, ptr %"control value 7.27", align 1
  store i32 %74, ptr %"control value 7.23", align 1
  br label %loop9

error15:                                          ; preds = %if.end13
  call void @tower_trap(ptr @7, i32 22857)
  unreachable

valid16:                                          ; preds = %loop.end10
  %75 = zext i8 %65 to i64
  store i64 %75, ptr %"control value 7.30", align 1
  %76 = load i64, ptr %"control value 7.24", align 1
  %77 = load i64, ptr %"control value 7.30", align 1
  %78 = or i64 %76, %77
  store i64 %78, ptr %"control value 7.31", align 1
  %79 = load i64, ptr %"control value 7.31", align 1
  ret i64 %79

error17:                                          ; preds = %loop.end10
  call void @tower_trap(ptr @8, i32 22857)
  unreachable
}

define internal i64 @tower.fn.float_pack(i8 zeroext %0, i32 %1, i64 %2, ptr %3) {
entry:
  %negative = alloca i8, align 1
  %exponent = alloca i32, align 4
  %extended = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %hidden = alloca i64, align 8
  %normal = alloca i64, align 8
  %minimum = alloca i32, align 4
  %"control check 8.0" = alloca i8, align 1
  %"control check 8.1" = alloca i8, align 1
  %significand = alloca i64, align 8
  %remainder = alloca i64, align 8
  %encoded = alloca i64, align 8
  %"aggregate value 8.0" = alloca ptr, align 4
  %"control value 8.0" = alloca ptr, align 4
  %"control value 8.1" = alloca [24 x i8], align 8
  %"control value 8.2" = alloca ptr, align 4
  %"control value 8.3" = alloca ptr, align 4
  %"control value 8.4" = alloca ptr, align 4
  %"control value 8.5" = alloca ptr, align 4
  %"control value 8.6" = alloca ptr, align 4
  %"control value 8.7" = alloca ptr, align 4
  %"control value 8.8" = alloca ptr, align 4
  %"control value 8.9" = alloca i32, align 4
  %"control value 8.10" = alloca ptr, align 4
  %"control value 8.11" = alloca ptr, align 4
  %"control value 8.12" = alloca ptr, align 4
  %"control value 8.13" = alloca ptr, align 4
  %"control value 8.14" = alloca i32, align 4
  %"control value 8.15" = alloca ptr, align 4
  %"control value 8.16" = alloca ptr, align 4
  %"control value 8.17" = alloca ptr, align 4
  %"control value 8.18" = alloca ptr, align 4
  %"control value 8.19" = alloca i64, align 8
  %"control value 8.20" = alloca ptr, align 4
  %"control value 8.21" = alloca ptr, align 4
  %"control value 8.22" = alloca ptr, align 4
  %"control value 8.23" = alloca ptr, align 4
  %"control value 8.24" = alloca i64, align 8
  %"control value 8.25" = alloca ptr, align 4
  %"control value 8.26" = alloca ptr, align 4
  %"control value 8.27" = alloca ptr, align 4
  %"control value 8.28" = alloca ptr, align 4
  %"control value 8.29" = alloca ptr, align 4
  %"control value 8.30" = alloca ptr, align 4
  %"control value 8.31" = alloca i32, align 4
  %"control value 8.32" = alloca ptr, align 4
  %"control value 8.33" = alloca ptr, align 4
  %"control value 8.34" = alloca ptr, align 4
  %"control value 8.35" = alloca ptr, align 4
  %"control value 8.36" = alloca i32, align 4
  %"control value 8.37" = alloca ptr, align 4
  %"control value 8.38" = alloca ptr, align 4
  %"control value 8.39" = alloca ptr, align 4
  %"control value 8.40" = alloca ptr, align 4
  %"control value 8.41" = alloca i64, align 8
  %"control value 8.42" = alloca ptr, align 4
  %"control value 8.43" = alloca ptr, align 4
  %"control value 8.44" = alloca ptr, align 4
  %"control value 8.45" = alloca ptr, align 4
  %"control value 8.46" = alloca i64, align 8
  %"control value 8.47" = alloca i64, align 8
  %"control value 8.48" = alloca i8, align 1
  %"control value 8.49" = alloca i8, align 1
  %"control value 8.50" = alloca [24 x i8], align 8
  %"control value 8.51" = alloca ptr, align 4
  %"control value 8.52" = alloca ptr, align 4
  %"control value 8.53" = alloca ptr, align 4
  %"control value 8.54" = alloca ptr, align 4
  %"control value 8.55" = alloca ptr, align 4
  %"control value 8.56" = alloca ptr, align 4
  %"control value 8.57" = alloca i32, align 4
  %"control value 8.58" = alloca ptr, align 4
  %"control value 8.59" = alloca ptr, align 4
  %"control value 8.60" = alloca ptr, align 4
  %"control value 8.61" = alloca ptr, align 4
  %"control value 8.62" = alloca i32, align 4
  %"control value 8.63" = alloca ptr, align 4
  %"control value 8.64" = alloca ptr, align 4
  %"control value 8.65" = alloca ptr, align 4
  %"control value 8.66" = alloca ptr, align 4
  %"control value 8.67" = alloca i64, align 8
  %"control value 8.68" = alloca ptr, align 4
  %"control value 8.69" = alloca ptr, align 4
  %"control value 8.70" = alloca ptr, align 4
  %"control value 8.71" = alloca ptr, align 4
  %"control value 8.72" = alloca i64, align 8
  %"control value 8.73" = alloca ptr, align 4
  %"control value 8.74" = alloca i64, align 8
  %"control value 8.75" = alloca i64, align 8
  %"control value 8.76" = alloca i32, align 4
  %"control value 8.77" = alloca i32, align 4
  %"control value 8.78" = alloca i32, align 4
  %"control value 8.79" = alloca i64, align 8
  %"control value 8.80" = alloca i8, align 1
  %"control value 8.81" = alloca i64, align 8
  %"control value 8.82" = alloca i32, align 4
  %"control value 8.83" = alloca i64, align 8
  %"control value 8.84" = alloca i32, align 4
  %"control value 8.85" = alloca i32, align 4
  %"control value 8.86" = alloca i32, align 4
  %"control value 8.87" = alloca i64, align 8
  %"control value 8.88" = alloca i8, align 1
  %"control value 8.89" = alloca i64, align 8
  %"control value 8.90" = alloca i32, align 4
  %"control value 8.91" = alloca i32, align 4
  %"control value 8.92" = alloca i32, align 4
  %"control value 8.93" = alloca i64, align 8
  %"control value 8.94" = alloca i64, align 8
  %"control value 8.95" = alloca i32, align 4
  %"control value 8.96" = alloca i32, align 4
  %"control value 8.97" = alloca i64, align 8
  %"control value 8.98" = alloca i8, align 1
  %"control value 8.99" = alloca i64, align 8
  %"control value 8.100" = alloca i32, align 4
  %"control value 8.101" = alloca i8, align 1
  %"control value 8.102" = alloca i8, align 1
  %"control value 8.103" = alloca ptr, align 4
  %"control value 8.104" = alloca i64, align 8
  %"control value 8.105" = alloca i64, align 8
  %"control value 8.106" = alloca ptr, align 4
  %"control value 8.107" = alloca i32, align 4
  %"control value 8.108" = alloca i32, align 4
  %"control value 8.109" = alloca i64, align 8
  %"control value 8.110" = alloca i64, align 8
  %"control value 8.111" = alloca i8, align 1
  %"control value 8.112" = alloca i8, align 1
  %"control value 8.113" = alloca i32, align 4
  %"control value 8.114" = alloca i32, align 4
  %"control value 8.115" = alloca i8, align 1
  %"control value 8.116" = alloca i8, align 1
  %"control value 8.117" = alloca ptr, align 4
  %"control value 8.118" = alloca i64, align 8
  %"control value 8.119" = alloca i32, align 4
  %"control value 8.120" = alloca i32, align 4
  %"control value 8.121" = alloca i64, align 8
  %"control value 8.122" = alloca i8, align 1
  %"control value 8.123" = alloca i64, align 8
  %"control value 8.124" = alloca i32, align 4
  %"control value 8.125" = alloca ptr, align 4
  %"control value 8.126" = alloca i32, align 4
  %"control value 8.127" = alloca i32, align 4
  %"control value 8.128" = alloca i32, align 4
  %"control value 8.129" = alloca i32, align 4
  %"control value 8.130" = alloca i8, align 1
  %"control value 8.131" = alloca ptr, align 4
  %"control value 8.132" = alloca i64, align 8
  %"control value 8.133" = alloca i32, align 4
  %"control value 8.134" = alloca i32, align 4
  %"control value 8.135" = alloca i32, align 4
  %"control value 8.136" = alloca i32, align 4
  %"control value 8.137" = alloca i64, align 8
  %"control value 8.138" = alloca ptr, align 4
  %"control value 8.139" = alloca i32, align 4
  %"control value 8.140" = alloca i64, align 8
  %"control value 8.141" = alloca i32, align 4
  %"control value 8.142" = alloca i32, align 4
  %"control value 8.143" = alloca i32, align 4
  %"control value 8.144" = alloca i64, align 8
  %"control value 8.145" = alloca i8, align 1
  %"control value 8.146" = alloca i64, align 8
  %"control value 8.147" = alloca i32, align 4
  %"control value 8.157" = alloca i64, align 8
  %"control value 8.158" = alloca i64, align 8
  %"control value 8.159" = alloca i32, align 4
  %"control value 8.160" = alloca i32, align 4
  %"control value 8.161" = alloca i64, align 8
  %"control value 8.162" = alloca i8, align 1
  %"control value 8.163" = alloca i64, align 8
  %"control value 8.164" = alloca i32, align 4
  %"control value 8.165" = alloca i64, align 8
  %"control value 8.166" = alloca i64, align 8
  %"control value 8.167" = alloca i64, align 8
  %"control value 8.168" = alloca i64, align 8
  %"control value 8.169" = alloca i8, align 1
  %"control value 8.170" = alloca i8, align 1
  %"control value 8.171" = alloca i64, align 8
  %"control value 8.172" = alloca i64, align 8
  %"control value 8.173" = alloca i8, align 1
  %"control value 8.174" = alloca i8, align 1
  %"control value 8.175" = alloca i64, align 8
  %"control value 8.176" = alloca i64, align 8
  %"control value 8.177" = alloca i8, align 1
  %"control value 8.178" = alloca ptr, align 4
  %"control value 8.179" = alloca i64, align 8
  %"control value 8.180" = alloca i64, align 8
  %"control value 8.181" = alloca i64, align 8
  %"control value 8.182" = alloca i64, align 8
  %"control value 8.183" = alloca i32, align 4
  %"control value 8.184" = alloca i32, align 4
  %"control value 8.185" = alloca i64, align 8
  %"control value 8.186" = alloca i8, align 1
  %"control value 8.187" = alloca i64, align 8
  %"control value 8.188" = alloca i32, align 4
  %"control value 8.189" = alloca i8, align 1
  %"control value 8.190" = alloca ptr, align 4
  %"control value 8.191" = alloca i64, align 8
  %"control value 8.192" = alloca i32, align 4
  %"control value 8.193" = alloca i32, align 4
  %"control value 8.194" = alloca i64, align 8
  %"control value 8.195" = alloca i8, align 1
  %"control value 8.196" = alloca i64, align 8
  %"control value 8.197" = alloca i32, align 4
  %"control value 8.198" = alloca ptr, align 4
  %"control value 8.199" = alloca i32, align 4
  %"control value 8.200" = alloca i32, align 4
  %"control value 8.201" = alloca i32, align 4
  %"control value 8.202" = alloca i32, align 4
  %"control value 8.203" = alloca i8, align 1
  %"control value 8.204" = alloca i64, align 8
  %"control value 8.205" = alloca i8, align 1
  %"control value 8.206" = alloca [24 x i8], align 8
  %"control value 8.207" = alloca ptr, align 4
  %"control value 8.208" = alloca ptr, align 4
  %"control value 8.209" = alloca ptr, align 4
  %"control value 8.210" = alloca ptr, align 4
  %"control value 8.211" = alloca ptr, align 4
  %"control value 8.212" = alloca ptr, align 4
  %"control value 8.213" = alloca i32, align 4
  %"control value 8.214" = alloca ptr, align 4
  %"control value 8.215" = alloca ptr, align 4
  %"control value 8.216" = alloca ptr, align 4
  %"control value 8.217" = alloca ptr, align 4
  %"control value 8.218" = alloca i32, align 4
  %"control value 8.219" = alloca ptr, align 4
  %"control value 8.220" = alloca ptr, align 4
  %"control value 8.221" = alloca ptr, align 4
  %"control value 8.222" = alloca ptr, align 4
  %"control value 8.223" = alloca i64, align 8
  %"control value 8.224" = alloca ptr, align 4
  %"control value 8.225" = alloca ptr, align 4
  %"control value 8.226" = alloca ptr, align 4
  %"control value 8.227" = alloca ptr, align 4
  %"control value 8.228" = alloca i64, align 8
  %"control value 8.229" = alloca ptr, align 4
  %"control value 8.230" = alloca i64, align 8
  %"control value 8.231" = alloca i64, align 8
  %"control value 8.232" = alloca i64, align 8
  %"control value 8.233" = alloca i8, align 1
  %"control value 8.234" = alloca ptr, align 4
  %"control value 8.235" = alloca i32, align 4
  %"control value 8.236" = alloca i32, align 4
  %"control value 8.237" = alloca i32, align 4
  %"control value 8.238" = alloca i64, align 8
  %"control value 8.239" = alloca i32, align 4
  %"control value 8.240" = alloca i32, align 4
  %"control value 8.241" = alloca i32, align 4
  %"control value 8.242" = alloca i64, align 8
  %"control value 8.243" = alloca i8, align 1
  %"control value 8.244" = alloca i64, align 8
  %"control value 8.245" = alloca i32, align 4
  %"control value 8.246" = alloca i64, align 8
  %"control value 8.247" = alloca i64, align 8
  %"control value 8.248" = alloca i64, align 8
  %"control value 8.249" = alloca i64, align 8
  %"control value 8.250" = alloca i64, align 8
  %"control value 8.251" = alloca i64, align 8
  %"control value 8.252" = alloca i8, align 1
  %"control value 8.253" = alloca [24 x i8], align 8
  %"control value 8.254" = alloca ptr, align 4
  %"control value 8.255" = alloca ptr, align 4
  %"control value 8.256" = alloca ptr, align 4
  %"control value 8.257" = alloca ptr, align 4
  %"control value 8.258" = alloca ptr, align 4
  %"control value 8.259" = alloca ptr, align 4
  %"control value 8.260" = alloca i32, align 4
  %"control value 8.261" = alloca ptr, align 4
  %"control value 8.262" = alloca ptr, align 4
  %"control value 8.263" = alloca ptr, align 4
  %"control value 8.264" = alloca ptr, align 4
  %"control value 8.265" = alloca i32, align 4
  %"control value 8.266" = alloca ptr, align 4
  %"control value 8.267" = alloca ptr, align 4
  %"control value 8.268" = alloca ptr, align 4
  %"control value 8.269" = alloca ptr, align 4
  %"control value 8.270" = alloca i64, align 8
  %"control value 8.271" = alloca ptr, align 4
  %"control value 8.272" = alloca ptr, align 4
  %"control value 8.273" = alloca ptr, align 4
  %"control value 8.274" = alloca ptr, align 4
  %"control value 8.275" = alloca i64, align 8
  %"control value 8.276" = alloca ptr, align 4
  %"control value 8.277" = alloca i64, align 8
  store i8 %0, ptr %negative, align 1
  store i32 %1, ptr %exponent, align 1
  store i64 %2, ptr %extended, align 1
  store ptr %3, ptr %"aggregate value 8.0", align 1
  store ptr %layout, ptr %"control value 8.0", align 1
  %4 = load ptr, ptr %"aggregate value 8.0", align 1
  store ptr %4, ptr %"control value 8.2", align 1
  store ptr %"control value 8.1", ptr %"control value 8.3", align 1
  %5 = load ptr, ptr %"control value 8.2", align 1
  store ptr %5, ptr %"control value 8.4", align 1
  %6 = load ptr, ptr %"control value 8.3", align 1
  store ptr %6, ptr %"control value 8.5", align 1
  %7 = load ptr, ptr %"control value 8.5", align 1
  %8 = getelementptr i8, ptr %7, i32 0
  store ptr %8, ptr %"control value 8.6", align 1
  %9 = load ptr, ptr %"control value 8.4", align 1
  store ptr %9, ptr %"control value 8.7", align 1
  %10 = load ptr, ptr %"control value 8.7", align 1
  %11 = getelementptr i8, ptr %10, i32 0
  store ptr %11, ptr %"control value 8.8", align 1
  %12 = load ptr, ptr %"control value 8.8", align 1
  %13 = load i32, ptr %12, align 1
  store i32 %13, ptr %"control value 8.9", align 1
  %14 = load ptr, ptr %"control value 8.6", align 1
  %15 = load i32, ptr %"control value 8.9", align 1
  store i32 %15, ptr %14, align 1
  %16 = load ptr, ptr %"control value 8.3", align 1
  store ptr %16, ptr %"control value 8.10", align 1
  %17 = load ptr, ptr %"control value 8.10", align 1
  %18 = getelementptr i8, ptr %17, i32 4
  store ptr %18, ptr %"control value 8.11", align 1
  %19 = load ptr, ptr %"control value 8.4", align 1
  store ptr %19, ptr %"control value 8.12", align 1
  %20 = load ptr, ptr %"control value 8.12", align 1
  %21 = getelementptr i8, ptr %20, i32 4
  store ptr %21, ptr %"control value 8.13", align 1
  %22 = load ptr, ptr %"control value 8.13", align 1
  %23 = load i32, ptr %22, align 1
  store i32 %23, ptr %"control value 8.14", align 1
  %24 = load ptr, ptr %"control value 8.11", align 1
  %25 = load i32, ptr %"control value 8.14", align 1
  store i32 %25, ptr %24, align 1
  %26 = load ptr, ptr %"control value 8.3", align 1
  store ptr %26, ptr %"control value 8.15", align 1
  %27 = load ptr, ptr %"control value 8.15", align 1
  %28 = getelementptr i8, ptr %27, i32 8
  store ptr %28, ptr %"control value 8.16", align 1
  %29 = load ptr, ptr %"control value 8.4", align 1
  store ptr %29, ptr %"control value 8.17", align 1
  %30 = load ptr, ptr %"control value 8.17", align 1
  %31 = getelementptr i8, ptr %30, i32 8
  store ptr %31, ptr %"control value 8.18", align 1
  %32 = load ptr, ptr %"control value 8.18", align 1
  %33 = load i64, ptr %32, align 1
  store i64 %33, ptr %"control value 8.19", align 1
  %34 = load ptr, ptr %"control value 8.16", align 1
  %35 = load i64, ptr %"control value 8.19", align 1
  store i64 %35, ptr %34, align 1
  %36 = load ptr, ptr %"control value 8.3", align 1
  store ptr %36, ptr %"control value 8.20", align 1
  %37 = load ptr, ptr %"control value 8.20", align 1
  %38 = getelementptr i8, ptr %37, i32 16
  store ptr %38, ptr %"control value 8.21", align 1
  %39 = load ptr, ptr %"control value 8.4", align 1
  store ptr %39, ptr %"control value 8.22", align 1
  %40 = load ptr, ptr %"control value 8.22", align 1
  %41 = getelementptr i8, ptr %40, i32 16
  store ptr %41, ptr %"control value 8.23", align 1
  %42 = load ptr, ptr %"control value 8.23", align 1
  %43 = load i64, ptr %42, align 1
  store i64 %43, ptr %"control value 8.24", align 1
  %44 = load ptr, ptr %"control value 8.21", align 1
  %45 = load i64, ptr %"control value 8.24", align 1
  store i64 %45, ptr %44, align 1
  %46 = load ptr, ptr %"control value 8.0", align 1
  store ptr %46, ptr %"control value 8.25", align 1
  store ptr %"control value 8.1", ptr %"control value 8.26", align 1
  %47 = load ptr, ptr %"control value 8.25", align 1
  store ptr %47, ptr %"control value 8.27", align 1
  %48 = load ptr, ptr %"control value 8.27", align 1
  %49 = getelementptr i8, ptr %48, i32 0
  store ptr %49, ptr %"control value 8.28", align 1
  %50 = load ptr, ptr %"control value 8.26", align 1
  store ptr %50, ptr %"control value 8.29", align 1
  %51 = load ptr, ptr %"control value 8.29", align 1
  %52 = getelementptr i8, ptr %51, i32 0
  store ptr %52, ptr %"control value 8.30", align 1
  %53 = load ptr, ptr %"control value 8.30", align 1
  %54 = load i32, ptr %53, align 1
  store i32 %54, ptr %"control value 8.31", align 1
  %55 = load ptr, ptr %"control value 8.28", align 1
  %56 = load i32, ptr %"control value 8.31", align 1
  store i32 %56, ptr %55, align 1
  %57 = load ptr, ptr %"control value 8.25", align 1
  store ptr %57, ptr %"control value 8.32", align 1
  %58 = load ptr, ptr %"control value 8.32", align 1
  %59 = getelementptr i8, ptr %58, i32 4
  store ptr %59, ptr %"control value 8.33", align 1
  %60 = load ptr, ptr %"control value 8.26", align 1
  store ptr %60, ptr %"control value 8.34", align 1
  %61 = load ptr, ptr %"control value 8.34", align 1
  %62 = getelementptr i8, ptr %61, i32 4
  store ptr %62, ptr %"control value 8.35", align 1
  %63 = load ptr, ptr %"control value 8.35", align 1
  %64 = load i32, ptr %63, align 1
  store i32 %64, ptr %"control value 8.36", align 1
  %65 = load ptr, ptr %"control value 8.33", align 1
  %66 = load i32, ptr %"control value 8.36", align 1
  store i32 %66, ptr %65, align 1
  %67 = load ptr, ptr %"control value 8.25", align 1
  store ptr %67, ptr %"control value 8.37", align 1
  %68 = load ptr, ptr %"control value 8.37", align 1
  %69 = getelementptr i8, ptr %68, i32 8
  store ptr %69, ptr %"control value 8.38", align 1
  %70 = load ptr, ptr %"control value 8.26", align 1
  store ptr %70, ptr %"control value 8.39", align 1
  %71 = load ptr, ptr %"control value 8.39", align 1
  %72 = getelementptr i8, ptr %71, i32 8
  store ptr %72, ptr %"control value 8.40", align 1
  %73 = load ptr, ptr %"control value 8.40", align 1
  %74 = load i64, ptr %73, align 1
  store i64 %74, ptr %"control value 8.41", align 1
  %75 = load ptr, ptr %"control value 8.38", align 1
  %76 = load i64, ptr %"control value 8.41", align 1
  store i64 %76, ptr %75, align 1
  %77 = load ptr, ptr %"control value 8.25", align 1
  store ptr %77, ptr %"control value 8.42", align 1
  %78 = load ptr, ptr %"control value 8.42", align 1
  %79 = getelementptr i8, ptr %78, i32 16
  store ptr %79, ptr %"control value 8.43", align 1
  %80 = load ptr, ptr %"control value 8.26", align 1
  store ptr %80, ptr %"control value 8.44", align 1
  %81 = load ptr, ptr %"control value 8.44", align 1
  %82 = getelementptr i8, ptr %81, i32 16
  store ptr %82, ptr %"control value 8.45", align 1
  %83 = load ptr, ptr %"control value 8.45", align 1
  %84 = load i64, ptr %83, align 1
  store i64 %84, ptr %"control value 8.46", align 1
  %85 = load ptr, ptr %"control value 8.43", align 1
  %86 = load i64, ptr %"control value 8.46", align 1
  store i64 %86, ptr %85, align 1
  %87 = load i64, ptr %extended, align 1
  store i64 %87, ptr %"control value 8.47", align 1
  %88 = load i64, ptr %"control value 8.47", align 1
  %89 = icmp eq i64 %88, 0
  %90 = zext i1 %89 to i8
  store i8 %90, ptr %"control value 8.48", align 1
  %91 = load i8, ptr %"control value 8.48", align 1
  %92 = icmp ne i8 %91, 0
  br i1 %92, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %93 = load i8, ptr %negative, align 1
  store i8 %93, ptr %"control value 8.49", align 1
  store ptr %"control value 8.50", ptr %"control value 8.51", align 1
  store ptr %layout, ptr %"control value 8.52", align 1
  %94 = load ptr, ptr %"control value 8.51", align 1
  store ptr %94, ptr %"control value 8.53", align 1
  %95 = load ptr, ptr %"control value 8.53", align 1
  %96 = getelementptr i8, ptr %95, i32 0
  store ptr %96, ptr %"control value 8.54", align 1
  %97 = load ptr, ptr %"control value 8.52", align 1
  store ptr %97, ptr %"control value 8.55", align 1
  %98 = load ptr, ptr %"control value 8.55", align 1
  %99 = getelementptr i8, ptr %98, i32 0
  store ptr %99, ptr %"control value 8.56", align 1
  %100 = load ptr, ptr %"control value 8.56", align 1
  %101 = load i32, ptr %100, align 1
  store i32 %101, ptr %"control value 8.57", align 1
  %102 = load ptr, ptr %"control value 8.54", align 1
  %103 = load i32, ptr %"control value 8.57", align 1
  store i32 %103, ptr %102, align 1
  %104 = load ptr, ptr %"control value 8.51", align 1
  store ptr %104, ptr %"control value 8.58", align 1
  %105 = load ptr, ptr %"control value 8.58", align 1
  %106 = getelementptr i8, ptr %105, i32 4
  store ptr %106, ptr %"control value 8.59", align 1
  %107 = load ptr, ptr %"control value 8.52", align 1
  store ptr %107, ptr %"control value 8.60", align 1
  %108 = load ptr, ptr %"control value 8.60", align 1
  %109 = getelementptr i8, ptr %108, i32 4
  store ptr %109, ptr %"control value 8.61", align 1
  %110 = load ptr, ptr %"control value 8.61", align 1
  %111 = load i32, ptr %110, align 1
  store i32 %111, ptr %"control value 8.62", align 1
  %112 = load ptr, ptr %"control value 8.59", align 1
  %113 = load i32, ptr %"control value 8.62", align 1
  store i32 %113, ptr %112, align 1
  %114 = load ptr, ptr %"control value 8.51", align 1
  store ptr %114, ptr %"control value 8.63", align 1
  %115 = load ptr, ptr %"control value 8.63", align 1
  %116 = getelementptr i8, ptr %115, i32 8
  store ptr %116, ptr %"control value 8.64", align 1
  %117 = load ptr, ptr %"control value 8.52", align 1
  store ptr %117, ptr %"control value 8.65", align 1
  %118 = load ptr, ptr %"control value 8.65", align 1
  %119 = getelementptr i8, ptr %118, i32 8
  store ptr %119, ptr %"control value 8.66", align 1
  %120 = load ptr, ptr %"control value 8.66", align 1
  %121 = load i64, ptr %120, align 1
  store i64 %121, ptr %"control value 8.67", align 1
  %122 = load ptr, ptr %"control value 8.64", align 1
  %123 = load i64, ptr %"control value 8.67", align 1
  store i64 %123, ptr %122, align 1
  %124 = load ptr, ptr %"control value 8.51", align 1
  store ptr %124, ptr %"control value 8.68", align 1
  %125 = load ptr, ptr %"control value 8.68", align 1
  %126 = getelementptr i8, ptr %125, i32 16
  store ptr %126, ptr %"control value 8.69", align 1
  %127 = load ptr, ptr %"control value 8.52", align 1
  store ptr %127, ptr %"control value 8.70", align 1
  %128 = load ptr, ptr %"control value 8.70", align 1
  %129 = getelementptr i8, ptr %128, i32 16
  store ptr %129, ptr %"control value 8.71", align 1
  %130 = load ptr, ptr %"control value 8.71", align 1
  %131 = load i64, ptr %130, align 1
  store i64 %131, ptr %"control value 8.72", align 1
  %132 = load ptr, ptr %"control value 8.69", align 1
  %133 = load i64, ptr %"control value 8.72", align 1
  store i64 %133, ptr %132, align 1
  store ptr %"control value 8.50", ptr %"control value 8.73", align 1
  %134 = load i8, ptr %"control value 8.49", align 1
  %135 = load ptr, ptr %"control value 8.73", align 1
  %136 = call i64 @tower.fn.float_signed(i64 0, i8 zeroext %134, ptr %135)
  store i64 %136, ptr %"control value 8.74", align 1
  %137 = load i64, ptr %"control value 8.74", align 1
  ret i64 %137

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  br i1 true, label %valid, label %error

valid:                                            ; preds = %if.end
  store i64 1, ptr %"control value 8.75", align 1
  %138 = getelementptr i8, ptr %layout, i32 0
  %139 = load i32, ptr %138, align 1
  store i32 %139, ptr %"control value 8.76", align 1
  %140 = load i32, ptr %"control value 8.76", align 1
  %141 = and i32 %140, 63
  store i32 %141, ptr %"control value 8.77", align 1
  %142 = load i32, ptr %"control value 8.77", align 1
  store i32 %142, ptr %"control value 8.78", align 1
  %143 = load i64, ptr %"control value 8.75", align 1
  store i64 %143, ptr %"control value 8.79", align 1
  br label %loop

error:                                            ; preds = %if.end
  call void @tower_trap(ptr @9, i32 23315)
  unreachable

loop:                                             ; preds = %if.end3, %valid
  %144 = load i32, ptr %"control value 8.78", align 1
  %145 = icmp eq i32 %144, 0
  %146 = zext i1 %145 to i8
  store i8 %146, ptr %"control value 8.80", align 1
  %147 = load i8, ptr %"control value 8.80", align 1
  %148 = icmp ne i8 %147, 0
  br i1 %148, label %if.body1, label %if.else2

loop.end:                                         ; preds = %if.body1
  %149 = load i64, ptr %"control value 8.79", align 1
  store i64 %149, ptr %hidden, align 1
  %150 = load i64, ptr %hidden, align 1
  store i64 %150, ptr %"control value 8.83", align 1
  store i32 3, ptr %"control value 8.84", align 1
  %151 = load i32, ptr %"control value 8.84", align 1
  %152 = and i32 %151, 63
  store i32 %152, ptr %"control value 8.85", align 1
  %153 = load i32, ptr %"control value 8.85", align 1
  store i32 %153, ptr %"control value 8.86", align 1
  %154 = load i64, ptr %"control value 8.83", align 1
  store i64 %154, ptr %"control value 8.87", align 1
  br label %loop4

if.body1:                                         ; preds = %loop
  br label %loop.end

if.else2:                                         ; preds = %loop
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %155 = load i64, ptr %"control value 8.79", align 1
  %156 = mul i64 %155, 2
  store i64 %156, ptr %"control value 8.81", align 1
  %157 = load i64, ptr %"control value 8.81", align 1
  store i64 %157, ptr %"control value 8.79", align 1
  %158 = load i32, ptr %"control value 8.78", align 1
  %159 = sub i32 %158, 1
  store i32 %159, ptr %"control value 8.82", align 1
  %160 = load i32, ptr %"control value 8.82", align 1
  store i32 %160, ptr %"control value 8.78", align 1
  br label %loop

loop4:                                            ; preds = %if.end8, %loop.end
  %161 = load i32, ptr %"control value 8.86", align 1
  %162 = icmp eq i32 %161, 0
  %163 = zext i1 %162 to i8
  store i8 %163, ptr %"control value 8.88", align 1
  %164 = load i8, ptr %"control value 8.88", align 1
  %165 = icmp ne i8 %164, 0
  br i1 %165, label %if.body6, label %if.else7

loop.end5:                                        ; preds = %if.body6
  %166 = load i64, ptr %"control value 8.87", align 1
  store i64 %166, ptr %normal, align 1
  %167 = getelementptr i8, ptr %layout, i32 4
  %168 = load i32, ptr %167, align 1
  store i32 %168, ptr %"control value 8.91", align 1
  %169 = load i32, ptr %"control value 8.91", align 1
  %170 = sub i32 1, %169
  store i32 %170, ptr %"control value 8.92", align 1
  %171 = load i32, ptr %"control value 8.92", align 1
  store i32 %171, ptr %minimum, align 1
  br label %loop9

if.body6:                                         ; preds = %loop4
  br label %loop.end5

if.else7:                                         ; preds = %loop4
  br label %if.end8

if.end8:                                          ; preds = %if.else7
  %172 = load i64, ptr %"control value 8.87", align 1
  %173 = mul i64 %172, 2
  store i64 %173, ptr %"control value 8.89", align 1
  %174 = load i64, ptr %"control value 8.89", align 1
  store i64 %174, ptr %"control value 8.87", align 1
  %175 = load i32, ptr %"control value 8.86", align 1
  %176 = sub i32 %175, 1
  store i32 %176, ptr %"control value 8.90", align 1
  %177 = load i32, ptr %"control value 8.90", align 1
  store i32 %177, ptr %"control value 8.86", align 1
  br label %loop4

loop9:                                            ; preds = %if.end18, %loop.end5
  %178 = load i64, ptr %extended, align 1
  store i64 %178, ptr %"control value 8.93", align 1
  %179 = load i64, ptr %normal, align 1
  store i64 %179, ptr %"control value 8.94", align 1
  store i32 1, ptr %"control value 8.95", align 1
  %180 = load i32, ptr %"control value 8.95", align 1
  store i32 %180, ptr %"control value 8.96", align 1
  %181 = load i64, ptr %"control value 8.94", align 1
  store i64 %181, ptr %"control value 8.97", align 1
  br label %loop11

loop.end10:                                       ; preds = %if.else17
  br label %loop19

loop11:                                           ; preds = %if.end15, %loop9
  %182 = load i32, ptr %"control value 8.96", align 1
  %183 = icmp eq i32 %182, 0
  %184 = zext i1 %183 to i8
  store i8 %184, ptr %"control value 8.98", align 1
  %185 = load i8, ptr %"control value 8.98", align 1
  %186 = icmp ne i8 %185, 0
  br i1 %186, label %if.body13, label %if.else14

loop.end12:                                       ; preds = %if.body13
  %187 = load i64, ptr %"control value 8.93", align 1
  %188 = load i64, ptr %"control value 8.97", align 1
  %189 = icmp uge i64 %187, %188
  %190 = zext i1 %189 to i8
  store i8 %190, ptr %"control value 8.101", align 1
  %191 = load i8, ptr %"control value 8.101", align 1
  store i8 %191, ptr %"control check 8.0", align 1
  %192 = load i8, ptr %"control check 8.0", align 1
  store i8 %192, ptr %"control value 8.102", align 1
  %193 = load i8, ptr %"control value 8.102", align 1
  %194 = icmp ne i8 %193, 0
  br i1 %194, label %if.body16, label %if.else17

if.body13:                                        ; preds = %loop11
  br label %loop.end12

if.else14:                                        ; preds = %loop11
  br label %if.end15

if.end15:                                         ; preds = %if.else14
  %195 = load i64, ptr %"control value 8.97", align 1
  %196 = mul i64 %195, 2
  store i64 %196, ptr %"control value 8.99", align 1
  %197 = load i64, ptr %"control value 8.99", align 1
  store i64 %197, ptr %"control value 8.97", align 1
  %198 = load i32, ptr %"control value 8.96", align 1
  %199 = sub i32 %198, 1
  store i32 %199, ptr %"control value 8.100", align 1
  %200 = load i32, ptr %"control value 8.100", align 1
  store i32 %200, ptr %"control value 8.96", align 1
  br label %loop11

if.body16:                                        ; preds = %loop.end12
  store ptr %extended, ptr %"control value 8.103", align 1
  %201 = load i64, ptr %extended, align 1
  store i64 %201, ptr %"control value 8.104", align 1
  %202 = load i64, ptr %"control value 8.104", align 1
  %203 = call i64 @tower.fn.float_shift_jam(i64 %202, i32 1)
  store i64 %203, ptr %"control value 8.105", align 1
  %204 = load ptr, ptr %"control value 8.103", align 1
  %205 = load i64, ptr %"control value 8.105", align 1
  store i64 %205, ptr %204, align 1
  store ptr %exponent, ptr %"control value 8.106", align 1
  %206 = load ptr, ptr %"control value 8.106", align 1
  %207 = load i32, ptr %206, align 1
  store i32 %207, ptr %"control value 8.107", align 1
  %208 = load i32, ptr %"control value 8.107", align 1
  %209 = add i32 %208, 1
  store i32 %209, ptr %"control value 8.108", align 1
  %210 = load ptr, ptr %"control value 8.106", align 1
  %211 = load i32, ptr %"control value 8.108", align 1
  store i32 %211, ptr %210, align 1
  br label %if.end18

if.else17:                                        ; preds = %loop.end12
  br label %loop.end10

if.end18:                                         ; preds = %if.body16
  br label %loop9

loop19:                                           ; preds = %if.end26, %loop.end10
  %212 = load i64, ptr %extended, align 1
  store i64 %212, ptr %"control value 8.109", align 1
  %213 = load i64, ptr %normal, align 1
  store i64 %213, ptr %"control value 8.110", align 1
  %214 = load i64, ptr %"control value 8.109", align 1
  %215 = load i64, ptr %"control value 8.110", align 1
  %216 = icmp ult i64 %214, %215
  %217 = zext i1 %216 to i8
  store i8 %217, ptr %"control value 8.111", align 1
  %218 = load i8, ptr %"control value 8.111", align 1
  store i8 %218, ptr %"control value 8.112", align 1
  %219 = load i8, ptr %"control value 8.111", align 1
  %220 = icmp ne i8 %219, 0
  br i1 %220, label %if.body21, label %if.else22

loop.end20:                                       ; preds = %if.else25
  %221 = load i32, ptr %exponent, align 1
  store i32 %221, ptr %"control value 8.128", align 1
  %222 = load i32, ptr %minimum, align 1
  store i32 %222, ptr %"control value 8.129", align 1
  %223 = load i32, ptr %"control value 8.128", align 1
  %224 = load i32, ptr %"control value 8.129", align 1
  %225 = icmp slt i32 %223, %224
  %226 = zext i1 %225 to i8
  store i8 %226, ptr %"control value 8.130", align 1
  %227 = load i8, ptr %"control value 8.130", align 1
  %228 = icmp ne i8 %227, 0
  br i1 %228, label %if.body32, label %if.else33

if.body21:                                        ; preds = %loop19
  %229 = load i32, ptr %exponent, align 1
  store i32 %229, ptr %"control value 8.113", align 1
  %230 = load i32, ptr %minimum, align 1
  store i32 %230, ptr %"control value 8.114", align 1
  %231 = load i32, ptr %"control value 8.113", align 1
  %232 = load i32, ptr %"control value 8.114", align 1
  %233 = icmp sgt i32 %231, %232
  %234 = zext i1 %233 to i8
  store i8 %234, ptr %"control value 8.115", align 1
  %235 = load i8, ptr %"control value 8.115", align 1
  store i8 %235, ptr %"control value 8.112", align 1
  br label %if.end23

if.else22:                                        ; preds = %loop19
  br label %if.end23

if.end23:                                         ; preds = %if.else22, %if.body21
  %236 = load i8, ptr %"control value 8.112", align 1
  store i8 %236, ptr %"control check 8.1", align 1
  %237 = load i8, ptr %"control check 8.1", align 1
  store i8 %237, ptr %"control value 8.116", align 1
  %238 = load i8, ptr %"control value 8.116", align 1
  %239 = icmp ne i8 %238, 0
  br i1 %239, label %if.body24, label %if.else25

if.body24:                                        ; preds = %if.end23
  store ptr %extended, ptr %"control value 8.117", align 1
  %240 = load ptr, ptr %"control value 8.117", align 1
  %241 = load i64, ptr %240, align 1
  store i64 %241, ptr %"control value 8.118", align 1
  store i32 1, ptr %"control value 8.119", align 1
  %242 = load i32, ptr %"control value 8.119", align 1
  store i32 %242, ptr %"control value 8.120", align 1
  %243 = load i64, ptr %"control value 8.118", align 1
  store i64 %243, ptr %"control value 8.121", align 1
  br label %loop27

if.else25:                                        ; preds = %if.end23
  br label %loop.end20

if.end26:                                         ; preds = %loop.end28
  br label %loop19

loop27:                                           ; preds = %if.end31, %if.body24
  %244 = load i32, ptr %"control value 8.120", align 1
  %245 = icmp eq i32 %244, 0
  %246 = zext i1 %245 to i8
  store i8 %246, ptr %"control value 8.122", align 1
  %247 = load i8, ptr %"control value 8.122", align 1
  %248 = icmp ne i8 %247, 0
  br i1 %248, label %if.body29, label %if.else30

loop.end28:                                       ; preds = %if.body29
  %249 = load ptr, ptr %"control value 8.117", align 1
  %250 = load i64, ptr %"control value 8.121", align 1
  store i64 %250, ptr %249, align 1
  store ptr %exponent, ptr %"control value 8.125", align 1
  %251 = load ptr, ptr %"control value 8.125", align 1
  %252 = load i32, ptr %251, align 1
  store i32 %252, ptr %"control value 8.126", align 1
  %253 = load i32, ptr %"control value 8.126", align 1
  %254 = sub i32 %253, 1
  store i32 %254, ptr %"control value 8.127", align 1
  %255 = load ptr, ptr %"control value 8.125", align 1
  %256 = load i32, ptr %"control value 8.127", align 1
  store i32 %256, ptr %255, align 1
  br label %if.end26

if.body29:                                        ; preds = %loop27
  br label %loop.end28

if.else30:                                        ; preds = %loop27
  br label %if.end31

if.end31:                                         ; preds = %if.else30
  %257 = load i64, ptr %"control value 8.121", align 1
  %258 = mul i64 %257, 2
  store i64 %258, ptr %"control value 8.123", align 1
  %259 = load i64, ptr %"control value 8.123", align 1
  store i64 %259, ptr %"control value 8.121", align 1
  %260 = load i32, ptr %"control value 8.120", align 1
  %261 = sub i32 %260, 1
  store i32 %261, ptr %"control value 8.124", align 1
  %262 = load i32, ptr %"control value 8.124", align 1
  store i32 %262, ptr %"control value 8.120", align 1
  br label %loop27

if.body32:                                        ; preds = %loop.end20
  store ptr %extended, ptr %"control value 8.131", align 1
  %263 = load i64, ptr %extended, align 1
  store i64 %263, ptr %"control value 8.132", align 1
  %264 = load i32, ptr %minimum, align 1
  store i32 %264, ptr %"control value 8.133", align 1
  %265 = load i32, ptr %exponent, align 1
  store i32 %265, ptr %"control value 8.134", align 1
  %266 = load i32, ptr %"control value 8.133", align 1
  %267 = load i32, ptr %"control value 8.134", align 1
  %268 = sub i32 %266, %267
  store i32 %268, ptr %"control value 8.135", align 1
  %269 = load i32, ptr %"control value 8.135", align 1
  %270 = sext i32 %269 to i64
  %271 = icmp sge i64 %270, 0
  %272 = icmp ule i64 %270, 4294967295
  %273 = and i1 %271, %272
  br i1 %273, label %valid35, label %error36

if.else33:                                        ; preds = %loop.end20
  br label %if.end34

if.end34:                                         ; preds = %valid35, %if.else33
  %274 = load i64, ptr %extended, align 1
  store i64 %274, ptr %"control value 8.140", align 1
  store i32 3, ptr %"control value 8.141", align 1
  %275 = load i32, ptr %"control value 8.141", align 1
  %276 = and i32 %275, 63
  store i32 %276, ptr %"control value 8.142", align 1
  %277 = load i32, ptr %"control value 8.142", align 1
  store i32 %277, ptr %"control value 8.143", align 1
  %278 = load i64, ptr %"control value 8.140", align 1
  store i64 %278, ptr %"control value 8.144", align 1
  br label %loop37

valid35:                                          ; preds = %if.body32
  store i32 %269, ptr %"control value 8.136", align 1
  %279 = load i64, ptr %"control value 8.132", align 1
  %280 = load i32, ptr %"control value 8.136", align 1
  %281 = call i64 @tower.fn.float_shift_jam(i64 %279, i32 %280)
  store i64 %281, ptr %"control value 8.137", align 1
  %282 = load ptr, ptr %"control value 8.131", align 1
  %283 = load i64, ptr %"control value 8.137", align 1
  store i64 %283, ptr %282, align 1
  store ptr %exponent, ptr %"control value 8.138", align 1
  %284 = load i32, ptr %minimum, align 1
  store i32 %284, ptr %"control value 8.139", align 1
  %285 = load ptr, ptr %"control value 8.138", align 1
  %286 = load i32, ptr %"control value 8.139", align 1
  store i32 %286, ptr %285, align 1
  br label %if.end34

error36:                                          ; preds = %if.body32
  call void @tower_trap(ptr @10, i32 23716)
  unreachable

loop37:                                           ; preds = %valid42, %if.end34
  %287 = load i32, ptr %"control value 8.143", align 1
  %288 = icmp eq i32 %287, 0
  %289 = zext i1 %288 to i8
  store i8 %289, ptr %"control value 8.145", align 1
  %290 = load i8, ptr %"control value 8.145", align 1
  %291 = icmp ne i8 %290, 0
  br i1 %291, label %if.body39, label %if.else40

loop.end38:                                       ; preds = %if.body39
  %292 = load i64, ptr %"control value 8.144", align 1
  store i64 %292, ptr %significand, align 1
  %293 = load i64, ptr %extended, align 1
  store i64 %293, ptr %"control value 8.157", align 1
  store i64 4, ptr %"control value 8.158", align 1
  store i32 1, ptr %"control value 8.159", align 1
  %294 = load i32, ptr %"control value 8.159", align 1
  store i32 %294, ptr %"control value 8.160", align 1
  %295 = load i64, ptr %"control value 8.158", align 1
  store i64 %295, ptr %"control value 8.161", align 1
  br label %loop44

if.body39:                                        ; preds = %loop37
  br label %loop.end38

if.else40:                                        ; preds = %loop37
  br label %if.end41

if.end41:                                         ; preds = %if.else40
  %296 = load i64, ptr %"control value 8.144", align 1
  br i1 true, label %valid42, label %error43

valid42:                                          ; preds = %if.end41
  %297 = udiv i64 %296, 2
  store i64 %297, ptr %"control value 8.146", align 1
  %298 = load i64, ptr %"control value 8.146", align 1
  store i64 %298, ptr %"control value 8.144", align 1
  %299 = load i32, ptr %"control value 8.143", align 1
  %300 = sub i32 %299, 1
  store i32 %300, ptr %"control value 8.147", align 1
  %301 = load i32, ptr %"control value 8.147", align 1
  store i32 %301, ptr %"control value 8.143", align 1
  br label %loop37

error43:                                          ; preds = %if.end41
  call void @tower_trap(ptr @11, i32 23315)
  unreachable

loop44:                                           ; preds = %if.end48, %loop.end38
  %302 = load i32, ptr %"control value 8.160", align 1
  %303 = icmp eq i32 %302, 0
  %304 = zext i1 %303 to i8
  store i8 %304, ptr %"control value 8.162", align 1
  %305 = load i8, ptr %"control value 8.162", align 1
  %306 = icmp ne i8 %305, 0
  br i1 %306, label %if.body46, label %if.else47

loop.end45:                                       ; preds = %if.body46
  %307 = load i64, ptr %"control value 8.161", align 1
  %308 = sub i64 %307, 1
  store i64 %308, ptr %"control value 8.165", align 1
  %309 = load i64, ptr %"control value 8.157", align 1
  %310 = load i64, ptr %"control value 8.165", align 1
  %311 = and i64 %309, %310
  store i64 %311, ptr %"control value 8.166", align 1
  %312 = load i64, ptr %"control value 8.166", align 1
  store i64 %312, ptr %remainder, align 1
  %313 = load i64, ptr %remainder, align 1
  store i64 %313, ptr %"control value 8.167", align 1
  store i64 4, ptr %"control value 8.168", align 1
  %314 = load i64, ptr %"control value 8.167", align 1
  %315 = load i64, ptr %"control value 8.168", align 1
  %316 = icmp ugt i64 %314, %315
  %317 = zext i1 %316 to i8
  store i8 %317, ptr %"control value 8.169", align 1
  %318 = load i8, ptr %"control value 8.169", align 1
  store i8 %318, ptr %"control value 8.170", align 1
  %319 = load i8, ptr %"control value 8.169", align 1
  %320 = icmp ne i8 %319, 0
  br i1 %320, label %if.body49, label %if.else50

if.body46:                                        ; preds = %loop44
  br label %loop.end45

if.else47:                                        ; preds = %loop44
  br label %if.end48

if.end48:                                         ; preds = %if.else47
  %321 = load i64, ptr %"control value 8.161", align 1
  %322 = mul i64 %321, 2
  store i64 %322, ptr %"control value 8.163", align 1
  %323 = load i64, ptr %"control value 8.163", align 1
  store i64 %323, ptr %"control value 8.161", align 1
  %324 = load i32, ptr %"control value 8.160", align 1
  %325 = sub i32 %324, 1
  store i32 %325, ptr %"control value 8.164", align 1
  %326 = load i32, ptr %"control value 8.164", align 1
  store i32 %326, ptr %"control value 8.160", align 1
  br label %loop44

if.body49:                                        ; preds = %loop.end45
  br label %if.end51

if.else50:                                        ; preds = %loop.end45
  %327 = load i64, ptr %remainder, align 1
  store i64 %327, ptr %"control value 8.171", align 1
  store i64 4, ptr %"control value 8.172", align 1
  %328 = load i64, ptr %"control value 8.171", align 1
  %329 = load i64, ptr %"control value 8.172", align 1
  %330 = icmp eq i64 %328, %329
  %331 = zext i1 %330 to i8
  store i8 %331, ptr %"control value 8.173", align 1
  %332 = load i8, ptr %"control value 8.173", align 1
  store i8 %332, ptr %"control value 8.174", align 1
  %333 = load i8, ptr %"control value 8.173", align 1
  %334 = icmp ne i8 %333, 0
  br i1 %334, label %if.body52, label %if.else53

if.end51:                                         ; preds = %if.end54, %if.body49
  %335 = load i8, ptr %"control value 8.170", align 1
  %336 = icmp ne i8 %335, 0
  br i1 %336, label %if.body55, label %if.else56

if.body52:                                        ; preds = %if.else50
  %337 = load i64, ptr %significand, align 1
  store i64 %337, ptr %"control value 8.175", align 1
  %338 = load i64, ptr %"control value 8.175", align 1
  %339 = and i64 %338, 1
  store i64 %339, ptr %"control value 8.176", align 1
  %340 = load i64, ptr %"control value 8.176", align 1
  %341 = icmp ne i64 %340, 0
  %342 = zext i1 %341 to i8
  store i8 %342, ptr %"control value 8.177", align 1
  %343 = load i8, ptr %"control value 8.177", align 1
  store i8 %343, ptr %"control value 8.174", align 1
  br label %if.end54

if.else53:                                        ; preds = %if.else50
  br label %if.end54

if.end54:                                         ; preds = %if.else53, %if.body52
  %344 = load i8, ptr %"control value 8.174", align 1
  store i8 %344, ptr %"control value 8.170", align 1
  br label %if.end51

if.body55:                                        ; preds = %if.end51
  store ptr %significand, ptr %"control value 8.178", align 1
  %345 = load ptr, ptr %"control value 8.178", align 1
  %346 = load i64, ptr %345, align 1
  store i64 %346, ptr %"control value 8.179", align 1
  %347 = load i64, ptr %"control value 8.179", align 1
  %348 = add i64 %347, 1
  store i64 %348, ptr %"control value 8.180", align 1
  %349 = load ptr, ptr %"control value 8.178", align 1
  %350 = load i64, ptr %"control value 8.180", align 1
  store i64 %350, ptr %349, align 1
  br label %if.end57

if.else56:                                        ; preds = %if.end51
  br label %if.end57

if.end57:                                         ; preds = %if.else56, %if.body55
  %351 = load i64, ptr %significand, align 1
  store i64 %351, ptr %"control value 8.181", align 1
  %352 = load i64, ptr %hidden, align 1
  store i64 %352, ptr %"control value 8.182", align 1
  store i32 1, ptr %"control value 8.183", align 1
  %353 = load i32, ptr %"control value 8.183", align 1
  store i32 %353, ptr %"control value 8.184", align 1
  %354 = load i64, ptr %"control value 8.182", align 1
  store i64 %354, ptr %"control value 8.185", align 1
  br label %loop58

loop58:                                           ; preds = %if.end62, %if.end57
  %355 = load i32, ptr %"control value 8.184", align 1
  %356 = icmp eq i32 %355, 0
  %357 = zext i1 %356 to i8
  store i8 %357, ptr %"control value 8.186", align 1
  %358 = load i8, ptr %"control value 8.186", align 1
  %359 = icmp ne i8 %358, 0
  br i1 %359, label %if.body60, label %if.else61

loop.end59:                                       ; preds = %if.body60
  %360 = load i64, ptr %"control value 8.181", align 1
  %361 = load i64, ptr %"control value 8.185", align 1
  %362 = icmp uge i64 %360, %361
  %363 = zext i1 %362 to i8
  store i8 %363, ptr %"control value 8.189", align 1
  %364 = load i8, ptr %"control value 8.189", align 1
  %365 = icmp ne i8 %364, 0
  br i1 %365, label %if.body63, label %if.else64

if.body60:                                        ; preds = %loop58
  br label %loop.end59

if.else61:                                        ; preds = %loop58
  br label %if.end62

if.end62:                                         ; preds = %if.else61
  %366 = load i64, ptr %"control value 8.185", align 1
  %367 = mul i64 %366, 2
  store i64 %367, ptr %"control value 8.187", align 1
  %368 = load i64, ptr %"control value 8.187", align 1
  store i64 %368, ptr %"control value 8.185", align 1
  %369 = load i32, ptr %"control value 8.184", align 1
  %370 = sub i32 %369, 1
  store i32 %370, ptr %"control value 8.188", align 1
  %371 = load i32, ptr %"control value 8.188", align 1
  store i32 %371, ptr %"control value 8.184", align 1
  br label %loop58

if.body63:                                        ; preds = %loop.end59
  store ptr %significand, ptr %"control value 8.190", align 1
  %372 = load ptr, ptr %"control value 8.190", align 1
  %373 = load i64, ptr %372, align 1
  store i64 %373, ptr %"control value 8.191", align 1
  store i32 1, ptr %"control value 8.192", align 1
  %374 = load i32, ptr %"control value 8.192", align 1
  store i32 %374, ptr %"control value 8.193", align 1
  %375 = load i64, ptr %"control value 8.191", align 1
  store i64 %375, ptr %"control value 8.194", align 1
  br label %loop66

if.else64:                                        ; preds = %loop.end59
  br label %if.end65

if.end65:                                         ; preds = %loop.end67, %if.else64
  %376 = load i32, ptr %exponent, align 1
  store i32 %376, ptr %"control value 8.201", align 1
  %377 = getelementptr i8, ptr %layout, i32 4
  %378 = load i32, ptr %377, align 1
  store i32 %378, ptr %"control value 8.202", align 1
  %379 = load i32, ptr %"control value 8.201", align 1
  %380 = load i32, ptr %"control value 8.202", align 1
  %381 = icmp sgt i32 %379, %380
  %382 = zext i1 %381 to i8
  store i8 %382, ptr %"control value 8.203", align 1
  %383 = load i8, ptr %"control value 8.203", align 1
  %384 = icmp ne i8 %383, 0
  br i1 %384, label %if.body73, label %if.else74

loop66:                                           ; preds = %valid71, %if.body63
  %385 = load i32, ptr %"control value 8.193", align 1
  %386 = icmp eq i32 %385, 0
  %387 = zext i1 %386 to i8
  store i8 %387, ptr %"control value 8.195", align 1
  %388 = load i8, ptr %"control value 8.195", align 1
  %389 = icmp ne i8 %388, 0
  br i1 %389, label %if.body68, label %if.else69

loop.end67:                                       ; preds = %if.body68
  %390 = load ptr, ptr %"control value 8.190", align 1
  %391 = load i64, ptr %"control value 8.194", align 1
  store i64 %391, ptr %390, align 1
  store ptr %exponent, ptr %"control value 8.198", align 1
  %392 = load ptr, ptr %"control value 8.198", align 1
  %393 = load i32, ptr %392, align 1
  store i32 %393, ptr %"control value 8.199", align 1
  %394 = load i32, ptr %"control value 8.199", align 1
  %395 = add i32 %394, 1
  store i32 %395, ptr %"control value 8.200", align 1
  %396 = load ptr, ptr %"control value 8.198", align 1
  %397 = load i32, ptr %"control value 8.200", align 1
  store i32 %397, ptr %396, align 1
  br label %if.end65

if.body68:                                        ; preds = %loop66
  br label %loop.end67

if.else69:                                        ; preds = %loop66
  br label %if.end70

if.end70:                                         ; preds = %if.else69
  %398 = load i64, ptr %"control value 8.194", align 1
  br i1 true, label %valid71, label %error72

valid71:                                          ; preds = %if.end70
  %399 = udiv i64 %398, 2
  store i64 %399, ptr %"control value 8.196", align 1
  %400 = load i64, ptr %"control value 8.196", align 1
  store i64 %400, ptr %"control value 8.194", align 1
  %401 = load i32, ptr %"control value 8.193", align 1
  %402 = sub i32 %401, 1
  store i32 %402, ptr %"control value 8.197", align 1
  %403 = load i32, ptr %"control value 8.197", align 1
  store i32 %403, ptr %"control value 8.193", align 1
  br label %loop66

error72:                                          ; preds = %if.end70
  call void @tower_trap(ptr @12, i32 24096)
  unreachable

if.body73:                                        ; preds = %if.end65
  %404 = getelementptr i8, ptr %layout, i32 16
  %405 = load i64, ptr %404, align 1
  store i64 %405, ptr %"control value 8.204", align 1
  %406 = load i8, ptr %negative, align 1
  store i8 %406, ptr %"control value 8.205", align 1
  store ptr %"control value 8.206", ptr %"control value 8.207", align 1
  store ptr %layout, ptr %"control value 8.208", align 1
  %407 = load ptr, ptr %"control value 8.207", align 1
  store ptr %407, ptr %"control value 8.209", align 1
  %408 = load ptr, ptr %"control value 8.209", align 1
  %409 = getelementptr i8, ptr %408, i32 0
  store ptr %409, ptr %"control value 8.210", align 1
  %410 = load ptr, ptr %"control value 8.208", align 1
  store ptr %410, ptr %"control value 8.211", align 1
  %411 = load ptr, ptr %"control value 8.211", align 1
  %412 = getelementptr i8, ptr %411, i32 0
  store ptr %412, ptr %"control value 8.212", align 1
  %413 = load ptr, ptr %"control value 8.212", align 1
  %414 = load i32, ptr %413, align 1
  store i32 %414, ptr %"control value 8.213", align 1
  %415 = load ptr, ptr %"control value 8.210", align 1
  %416 = load i32, ptr %"control value 8.213", align 1
  store i32 %416, ptr %415, align 1
  %417 = load ptr, ptr %"control value 8.207", align 1
  store ptr %417, ptr %"control value 8.214", align 1
  %418 = load ptr, ptr %"control value 8.214", align 1
  %419 = getelementptr i8, ptr %418, i32 4
  store ptr %419, ptr %"control value 8.215", align 1
  %420 = load ptr, ptr %"control value 8.208", align 1
  store ptr %420, ptr %"control value 8.216", align 1
  %421 = load ptr, ptr %"control value 8.216", align 1
  %422 = getelementptr i8, ptr %421, i32 4
  store ptr %422, ptr %"control value 8.217", align 1
  %423 = load ptr, ptr %"control value 8.217", align 1
  %424 = load i32, ptr %423, align 1
  store i32 %424, ptr %"control value 8.218", align 1
  %425 = load ptr, ptr %"control value 8.215", align 1
  %426 = load i32, ptr %"control value 8.218", align 1
  store i32 %426, ptr %425, align 1
  %427 = load ptr, ptr %"control value 8.207", align 1
  store ptr %427, ptr %"control value 8.219", align 1
  %428 = load ptr, ptr %"control value 8.219", align 1
  %429 = getelementptr i8, ptr %428, i32 8
  store ptr %429, ptr %"control value 8.220", align 1
  %430 = load ptr, ptr %"control value 8.208", align 1
  store ptr %430, ptr %"control value 8.221", align 1
  %431 = load ptr, ptr %"control value 8.221", align 1
  %432 = getelementptr i8, ptr %431, i32 8
  store ptr %432, ptr %"control value 8.222", align 1
  %433 = load ptr, ptr %"control value 8.222", align 1
  %434 = load i64, ptr %433, align 1
  store i64 %434, ptr %"control value 8.223", align 1
  %435 = load ptr, ptr %"control value 8.220", align 1
  %436 = load i64, ptr %"control value 8.223", align 1
  store i64 %436, ptr %435, align 1
  %437 = load ptr, ptr %"control value 8.207", align 1
  store ptr %437, ptr %"control value 8.224", align 1
  %438 = load ptr, ptr %"control value 8.224", align 1
  %439 = getelementptr i8, ptr %438, i32 16
  store ptr %439, ptr %"control value 8.225", align 1
  %440 = load ptr, ptr %"control value 8.208", align 1
  store ptr %440, ptr %"control value 8.226", align 1
  %441 = load ptr, ptr %"control value 8.226", align 1
  %442 = getelementptr i8, ptr %441, i32 16
  store ptr %442, ptr %"control value 8.227", align 1
  %443 = load ptr, ptr %"control value 8.227", align 1
  %444 = load i64, ptr %443, align 1
  store i64 %444, ptr %"control value 8.228", align 1
  %445 = load ptr, ptr %"control value 8.225", align 1
  %446 = load i64, ptr %"control value 8.228", align 1
  store i64 %446, ptr %445, align 1
  store ptr %"control value 8.206", ptr %"control value 8.229", align 1
  %447 = load i64, ptr %"control value 8.204", align 1
  %448 = load i8, ptr %"control value 8.205", align 1
  %449 = load ptr, ptr %"control value 8.229", align 1
  %450 = call i64 @tower.fn.float_signed(i64 %447, i8 zeroext %448, ptr %449)
  store i64 %450, ptr %"control value 8.230", align 1
  %451 = load i64, ptr %"control value 8.230", align 1
  ret i64 %451

if.else74:                                        ; preds = %if.end65
  br label %if.end75

if.end75:                                         ; preds = %if.else74
  store i64 0, ptr %encoded, align 1
  %452 = load i64, ptr %significand, align 1
  store i64 %452, ptr %"control value 8.231", align 1
  %453 = load i64, ptr %hidden, align 1
  store i64 %453, ptr %"control value 8.232", align 1
  %454 = load i64, ptr %"control value 8.231", align 1
  %455 = load i64, ptr %"control value 8.232", align 1
  %456 = icmp uge i64 %454, %455
  %457 = zext i1 %456 to i8
  store i8 %457, ptr %"control value 8.233", align 1
  %458 = load i8, ptr %"control value 8.233", align 1
  %459 = icmp ne i8 %458, 0
  br i1 %459, label %if.body76, label %if.else77

if.body76:                                        ; preds = %if.end75
  store ptr %encoded, ptr %"control value 8.234", align 1
  %460 = load i32, ptr %exponent, align 1
  store i32 %460, ptr %"control value 8.235", align 1
  %461 = getelementptr i8, ptr %layout, i32 4
  %462 = load i32, ptr %461, align 1
  store i32 %462, ptr %"control value 8.236", align 1
  %463 = load i32, ptr %"control value 8.235", align 1
  %464 = load i32, ptr %"control value 8.236", align 1
  %465 = add i32 %463, %464
  store i32 %465, ptr %"control value 8.237", align 1
  %466 = load i32, ptr %"control value 8.237", align 1
  %467 = sext i32 %466 to i64
  %468 = icmp sge i64 %467, 0
  %469 = icmp ule i64 %467, -1
  %470 = and i1 %468, %469
  br i1 %470, label %valid79, label %error80

if.else77:                                        ; preds = %if.end75
  br label %if.end78

if.end78:                                         ; preds = %loop.end82, %if.else77
  %471 = load i64, ptr %encoded, align 1
  store i64 %471, ptr %"control value 8.246", align 1
  %472 = load i64, ptr %significand, align 1
  store i64 %472, ptr %"control value 8.247", align 1
  %473 = load i64, ptr %hidden, align 1
  store i64 %473, ptr %"control value 8.248", align 1
  %474 = load i64, ptr %"control value 8.248", align 1
  %475 = sub i64 %474, 1
  store i64 %475, ptr %"control value 8.249", align 1
  %476 = load i64, ptr %"control value 8.247", align 1
  %477 = load i64, ptr %"control value 8.249", align 1
  %478 = and i64 %476, %477
  store i64 %478, ptr %"control value 8.250", align 1
  %479 = load i64, ptr %"control value 8.246", align 1
  %480 = load i64, ptr %"control value 8.250", align 1
  %481 = or i64 %479, %480
  store i64 %481, ptr %"control value 8.251", align 1
  %482 = load i8, ptr %negative, align 1
  store i8 %482, ptr %"control value 8.252", align 1
  store ptr %"control value 8.253", ptr %"control value 8.254", align 1
  store ptr %layout, ptr %"control value 8.255", align 1
  %483 = load ptr, ptr %"control value 8.254", align 1
  store ptr %483, ptr %"control value 8.256", align 1
  %484 = load ptr, ptr %"control value 8.256", align 1
  %485 = getelementptr i8, ptr %484, i32 0
  store ptr %485, ptr %"control value 8.257", align 1
  %486 = load ptr, ptr %"control value 8.255", align 1
  store ptr %486, ptr %"control value 8.258", align 1
  %487 = load ptr, ptr %"control value 8.258", align 1
  %488 = getelementptr i8, ptr %487, i32 0
  store ptr %488, ptr %"control value 8.259", align 1
  %489 = load ptr, ptr %"control value 8.259", align 1
  %490 = load i32, ptr %489, align 1
  store i32 %490, ptr %"control value 8.260", align 1
  %491 = load ptr, ptr %"control value 8.257", align 1
  %492 = load i32, ptr %"control value 8.260", align 1
  store i32 %492, ptr %491, align 1
  %493 = load ptr, ptr %"control value 8.254", align 1
  store ptr %493, ptr %"control value 8.261", align 1
  %494 = load ptr, ptr %"control value 8.261", align 1
  %495 = getelementptr i8, ptr %494, i32 4
  store ptr %495, ptr %"control value 8.262", align 1
  %496 = load ptr, ptr %"control value 8.255", align 1
  store ptr %496, ptr %"control value 8.263", align 1
  %497 = load ptr, ptr %"control value 8.263", align 1
  %498 = getelementptr i8, ptr %497, i32 4
  store ptr %498, ptr %"control value 8.264", align 1
  %499 = load ptr, ptr %"control value 8.264", align 1
  %500 = load i32, ptr %499, align 1
  store i32 %500, ptr %"control value 8.265", align 1
  %501 = load ptr, ptr %"control value 8.262", align 1
  %502 = load i32, ptr %"control value 8.265", align 1
  store i32 %502, ptr %501, align 1
  %503 = load ptr, ptr %"control value 8.254", align 1
  store ptr %503, ptr %"control value 8.266", align 1
  %504 = load ptr, ptr %"control value 8.266", align 1
  %505 = getelementptr i8, ptr %504, i32 8
  store ptr %505, ptr %"control value 8.267", align 1
  %506 = load ptr, ptr %"control value 8.255", align 1
  store ptr %506, ptr %"control value 8.268", align 1
  %507 = load ptr, ptr %"control value 8.268", align 1
  %508 = getelementptr i8, ptr %507, i32 8
  store ptr %508, ptr %"control value 8.269", align 1
  %509 = load ptr, ptr %"control value 8.269", align 1
  %510 = load i64, ptr %509, align 1
  store i64 %510, ptr %"control value 8.270", align 1
  %511 = load ptr, ptr %"control value 8.267", align 1
  %512 = load i64, ptr %"control value 8.270", align 1
  store i64 %512, ptr %511, align 1
  %513 = load ptr, ptr %"control value 8.254", align 1
  store ptr %513, ptr %"control value 8.271", align 1
  %514 = load ptr, ptr %"control value 8.271", align 1
  %515 = getelementptr i8, ptr %514, i32 16
  store ptr %515, ptr %"control value 8.272", align 1
  %516 = load ptr, ptr %"control value 8.255", align 1
  store ptr %516, ptr %"control value 8.273", align 1
  %517 = load ptr, ptr %"control value 8.273", align 1
  %518 = getelementptr i8, ptr %517, i32 16
  store ptr %518, ptr %"control value 8.274", align 1
  %519 = load ptr, ptr %"control value 8.274", align 1
  %520 = load i64, ptr %519, align 1
  store i64 %520, ptr %"control value 8.275", align 1
  %521 = load ptr, ptr %"control value 8.272", align 1
  %522 = load i64, ptr %"control value 8.275", align 1
  store i64 %522, ptr %521, align 1
  store ptr %"control value 8.253", ptr %"control value 8.276", align 1
  %523 = load i64, ptr %"control value 8.251", align 1
  %524 = load i8, ptr %"control value 8.252", align 1
  %525 = load ptr, ptr %"control value 8.276", align 1
  %526 = call i64 @tower.fn.float_signed(i64 %523, i8 zeroext %524, ptr %525)
  store i64 %526, ptr %"control value 8.277", align 1
  %527 = load i64, ptr %"control value 8.277", align 1
  ret i64 %527

valid79:                                          ; preds = %if.body76
  %528 = sext i32 %466 to i64
  store i64 %528, ptr %"control value 8.238", align 1
  %529 = getelementptr i8, ptr %layout, i32 0
  %530 = load i32, ptr %529, align 1
  store i32 %530, ptr %"control value 8.239", align 1
  %531 = load i32, ptr %"control value 8.239", align 1
  %532 = and i32 %531, 63
  store i32 %532, ptr %"control value 8.240", align 1
  %533 = load i32, ptr %"control value 8.240", align 1
  store i32 %533, ptr %"control value 8.241", align 1
  %534 = load i64, ptr %"control value 8.238", align 1
  store i64 %534, ptr %"control value 8.242", align 1
  br label %loop81

error80:                                          ; preds = %if.body76
  call void @tower_trap(ptr @13, i32 24276)
  unreachable

loop81:                                           ; preds = %if.end85, %valid79
  %535 = load i32, ptr %"control value 8.241", align 1
  %536 = icmp eq i32 %535, 0
  %537 = zext i1 %536 to i8
  store i8 %537, ptr %"control value 8.243", align 1
  %538 = load i8, ptr %"control value 8.243", align 1
  %539 = icmp ne i8 %538, 0
  br i1 %539, label %if.body83, label %if.else84

loop.end82:                                       ; preds = %if.body83
  %540 = load ptr, ptr %"control value 8.234", align 1
  %541 = load i64, ptr %"control value 8.242", align 1
  store i64 %541, ptr %540, align 1
  br label %if.end78

if.body83:                                        ; preds = %loop81
  br label %loop.end82

if.else84:                                        ; preds = %loop81
  br label %if.end85

if.end85:                                         ; preds = %if.else84
  %542 = load i64, ptr %"control value 8.242", align 1
  %543 = mul i64 %542, 2
  store i64 %543, ptr %"control value 8.244", align 1
  %544 = load i64, ptr %"control value 8.244", align 1
  store i64 %544, ptr %"control value 8.242", align 1
  %545 = load i32, ptr %"control value 8.241", align 1
  %546 = sub i32 %545, 1
  store i32 %546, ptr %"control value 8.245", align 1
  %547 = load i32, ptr %"control value 8.245", align 1
  store i32 %547, ptr %"control value 8.241", align 1
  br label %loop81
}

define internal i64 @tower.fn.float_add_bits(i64 %0, i64 %1, ptr %2) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %left = alloca [24 x i8], align 8
  %right = alloca [24 x i8], align 8
  %swap = alloca [24 x i8], align 8
  %x = alloca i64, align 8
  %y = alloca i64, align 8
  %sum = alloca i64, align 8
  %"aggregate value 9.0" = alloca ptr, align 4
  %"control value 9.0" = alloca ptr, align 4
  %"control value 9.1" = alloca [24 x i8], align 8
  %"control value 9.2" = alloca ptr, align 4
  %"control value 9.3" = alloca ptr, align 4
  %"control value 9.4" = alloca ptr, align 4
  %"control value 9.5" = alloca ptr, align 4
  %"control value 9.6" = alloca ptr, align 4
  %"control value 9.7" = alloca ptr, align 4
  %"control value 9.8" = alloca ptr, align 4
  %"control value 9.9" = alloca i32, align 4
  %"control value 9.10" = alloca ptr, align 4
  %"control value 9.11" = alloca ptr, align 4
  %"control value 9.12" = alloca ptr, align 4
  %"control value 9.13" = alloca ptr, align 4
  %"control value 9.14" = alloca i32, align 4
  %"control value 9.15" = alloca ptr, align 4
  %"control value 9.16" = alloca ptr, align 4
  %"control value 9.17" = alloca ptr, align 4
  %"control value 9.18" = alloca ptr, align 4
  %"control value 9.19" = alloca i64, align 8
  %"control value 9.20" = alloca ptr, align 4
  %"control value 9.21" = alloca ptr, align 4
  %"control value 9.22" = alloca ptr, align 4
  %"control value 9.23" = alloca ptr, align 4
  %"control value 9.24" = alloca i64, align 8
  %"control value 9.25" = alloca ptr, align 4
  %"control value 9.26" = alloca ptr, align 4
  %"control value 9.27" = alloca ptr, align 4
  %"control value 9.28" = alloca ptr, align 4
  %"control value 9.29" = alloca ptr, align 4
  %"control value 9.30" = alloca ptr, align 4
  %"control value 9.31" = alloca i32, align 4
  %"control value 9.32" = alloca ptr, align 4
  %"control value 9.33" = alloca ptr, align 4
  %"control value 9.34" = alloca ptr, align 4
  %"control value 9.35" = alloca ptr, align 4
  %"control value 9.36" = alloca i32, align 4
  %"control value 9.37" = alloca ptr, align 4
  %"control value 9.38" = alloca ptr, align 4
  %"control value 9.39" = alloca ptr, align 4
  %"control value 9.40" = alloca ptr, align 4
  %"control value 9.41" = alloca i64, align 8
  %"control value 9.42" = alloca ptr, align 4
  %"control value 9.43" = alloca ptr, align 4
  %"control value 9.44" = alloca ptr, align 4
  %"control value 9.45" = alloca ptr, align 4
  %"control value 9.46" = alloca i64, align 8
  %"control value 9.47" = alloca ptr, align 4
  %"control value 9.48" = alloca [24 x i8], align 8
  %"control value 9.49" = alloca i64, align 8
  %"control value 9.50" = alloca [24 x i8], align 8
  %"control value 9.51" = alloca ptr, align 4
  %"control value 9.52" = alloca ptr, align 4
  %"control value 9.53" = alloca ptr, align 4
  %"control value 9.54" = alloca ptr, align 4
  %"control value 9.55" = alloca ptr, align 4
  %"control value 9.56" = alloca ptr, align 4
  %"control value 9.57" = alloca i32, align 4
  %"control value 9.58" = alloca ptr, align 4
  %"control value 9.59" = alloca ptr, align 4
  %"control value 9.60" = alloca ptr, align 4
  %"control value 9.61" = alloca ptr, align 4
  %"control value 9.62" = alloca i32, align 4
  %"control value 9.63" = alloca ptr, align 4
  %"control value 9.64" = alloca ptr, align 4
  %"control value 9.65" = alloca ptr, align 4
  %"control value 9.66" = alloca ptr, align 4
  %"control value 9.67" = alloca i64, align 8
  %"control value 9.68" = alloca ptr, align 4
  %"control value 9.69" = alloca ptr, align 4
  %"control value 9.70" = alloca ptr, align 4
  %"control value 9.71" = alloca ptr, align 4
  %"control value 9.72" = alloca i64, align 8
  %"control value 9.73" = alloca ptr, align 4
  %"control value 9.74" = alloca ptr, align 4
  %"control value 9.75" = alloca ptr, align 4
  %"control value 9.76" = alloca ptr, align 4
  %"control value 9.77" = alloca ptr, align 4
  %"control value 9.78" = alloca ptr, align 4
  %"control value 9.79" = alloca ptr, align 4
  %"control value 9.80" = alloca ptr, align 4
  %"control value 9.81" = alloca i8, align 1
  %"control value 9.82" = alloca ptr, align 4
  %"control value 9.83" = alloca ptr, align 4
  %"control value 9.84" = alloca ptr, align 4
  %"control value 9.85" = alloca ptr, align 4
  %"control value 9.86" = alloca i32, align 4
  %"control value 9.87" = alloca ptr, align 4
  %"control value 9.88" = alloca ptr, align 4
  %"control value 9.89" = alloca ptr, align 4
  %"control value 9.90" = alloca ptr, align 4
  %"control value 9.91" = alloca i64, align 8
  %"control value 9.92" = alloca ptr, align 4
  %"control value 9.93" = alloca ptr, align 4
  %"control value 9.94" = alloca ptr, align 4
  %"control value 9.95" = alloca ptr, align 4
  %"control value 9.96" = alloca i32, align 4
  %"control value 9.97" = alloca ptr, align 4
  %"control value 9.98" = alloca [24 x i8], align 8
  %"control value 9.99" = alloca i64, align 8
  %"control value 9.100" = alloca [24 x i8], align 8
  %"control value 9.101" = alloca ptr, align 4
  %"control value 9.102" = alloca ptr, align 4
  %"control value 9.103" = alloca ptr, align 4
  %"control value 9.104" = alloca ptr, align 4
  %"control value 9.105" = alloca ptr, align 4
  %"control value 9.106" = alloca ptr, align 4
  %"control value 9.107" = alloca i32, align 4
  %"control value 9.108" = alloca ptr, align 4
  %"control value 9.109" = alloca ptr, align 4
  %"control value 9.110" = alloca ptr, align 4
  %"control value 9.111" = alloca ptr, align 4
  %"control value 9.112" = alloca i32, align 4
  %"control value 9.113" = alloca ptr, align 4
  %"control value 9.114" = alloca ptr, align 4
  %"control value 9.115" = alloca ptr, align 4
  %"control value 9.116" = alloca ptr, align 4
  %"control value 9.117" = alloca i64, align 8
  %"control value 9.118" = alloca ptr, align 4
  %"control value 9.119" = alloca ptr, align 4
  %"control value 9.120" = alloca ptr, align 4
  %"control value 9.121" = alloca ptr, align 4
  %"control value 9.122" = alloca i64, align 8
  %"control value 9.123" = alloca ptr, align 4
  %"control value 9.124" = alloca ptr, align 4
  %"control value 9.125" = alloca ptr, align 4
  %"control value 9.126" = alloca ptr, align 4
  %"control value 9.127" = alloca ptr, align 4
  %"control value 9.128" = alloca ptr, align 4
  %"control value 9.129" = alloca ptr, align 4
  %"control value 9.130" = alloca ptr, align 4
  %"control value 9.131" = alloca i8, align 1
  %"control value 9.132" = alloca ptr, align 4
  %"control value 9.133" = alloca ptr, align 4
  %"control value 9.134" = alloca ptr, align 4
  %"control value 9.135" = alloca ptr, align 4
  %"control value 9.136" = alloca i32, align 4
  %"control value 9.137" = alloca ptr, align 4
  %"control value 9.138" = alloca ptr, align 4
  %"control value 9.139" = alloca ptr, align 4
  %"control value 9.140" = alloca ptr, align 4
  %"control value 9.141" = alloca i64, align 8
  %"control value 9.142" = alloca ptr, align 4
  %"control value 9.143" = alloca ptr, align 4
  %"control value 9.144" = alloca ptr, align 4
  %"control value 9.145" = alloca ptr, align 4
  %"control value 9.146" = alloca i32, align 4
  %"control value 9.147" = alloca i32, align 4
  %"control value 9.148" = alloca i8, align 1
  %"control value 9.149" = alloca i8, align 1
  %"control value 9.150" = alloca i32, align 4
  %"control value 9.151" = alloca i8, align 1
  %"control value 9.152" = alloca [24 x i8], align 8
  %"control value 9.153" = alloca ptr, align 4
  %"control value 9.154" = alloca ptr, align 4
  %"control value 9.155" = alloca ptr, align 4
  %"control value 9.156" = alloca ptr, align 4
  %"control value 9.157" = alloca ptr, align 4
  %"control value 9.158" = alloca ptr, align 4
  %"control value 9.159" = alloca i32, align 4
  %"control value 9.160" = alloca ptr, align 4
  %"control value 9.161" = alloca ptr, align 4
  %"control value 9.162" = alloca ptr, align 4
  %"control value 9.163" = alloca ptr, align 4
  %"control value 9.164" = alloca i32, align 4
  %"control value 9.165" = alloca ptr, align 4
  %"control value 9.166" = alloca ptr, align 4
  %"control value 9.167" = alloca ptr, align 4
  %"control value 9.168" = alloca ptr, align 4
  %"control value 9.169" = alloca i64, align 8
  %"control value 9.170" = alloca ptr, align 4
  %"control value 9.171" = alloca ptr, align 4
  %"control value 9.172" = alloca ptr, align 4
  %"control value 9.173" = alloca ptr, align 4
  %"control value 9.174" = alloca i64, align 8
  %"control value 9.175" = alloca ptr, align 4
  %"control value 9.176" = alloca i64, align 8
  %"control value 9.177" = alloca i32, align 4
  %"control value 9.178" = alloca i8, align 1
  %"control value 9.179" = alloca i32, align 4
  %"control value 9.180" = alloca i8, align 1
  %"control value 9.181" = alloca i8, align 1
  %"control value 9.182" = alloca i8, align 1
  %"control value 9.183" = alloca i8, align 1
  %"control value 9.184" = alloca i8, align 1
  %"control value 9.185" = alloca [24 x i8], align 8
  %"control value 9.186" = alloca ptr, align 4
  %"control value 9.187" = alloca ptr, align 4
  %"control value 9.188" = alloca ptr, align 4
  %"control value 9.189" = alloca ptr, align 4
  %"control value 9.190" = alloca ptr, align 4
  %"control value 9.191" = alloca ptr, align 4
  %"control value 9.192" = alloca i32, align 4
  %"control value 9.193" = alloca ptr, align 4
  %"control value 9.194" = alloca ptr, align 4
  %"control value 9.195" = alloca ptr, align 4
  %"control value 9.196" = alloca ptr, align 4
  %"control value 9.197" = alloca i32, align 4
  %"control value 9.198" = alloca ptr, align 4
  %"control value 9.199" = alloca ptr, align 4
  %"control value 9.200" = alloca ptr, align 4
  %"control value 9.201" = alloca ptr, align 4
  %"control value 9.202" = alloca i64, align 8
  %"control value 9.203" = alloca ptr, align 4
  %"control value 9.204" = alloca ptr, align 4
  %"control value 9.205" = alloca ptr, align 4
  %"control value 9.206" = alloca ptr, align 4
  %"control value 9.207" = alloca i64, align 8
  %"control value 9.208" = alloca ptr, align 4
  %"control value 9.209" = alloca i64, align 8
  %"control value 9.210" = alloca i64, align 8
  %"control value 9.211" = alloca i8, align 1
  %"control value 9.212" = alloca [24 x i8], align 8
  %"control value 9.213" = alloca ptr, align 4
  %"control value 9.214" = alloca ptr, align 4
  %"control value 9.215" = alloca ptr, align 4
  %"control value 9.216" = alloca ptr, align 4
  %"control value 9.217" = alloca ptr, align 4
  %"control value 9.218" = alloca ptr, align 4
  %"control value 9.219" = alloca i32, align 4
  %"control value 9.220" = alloca ptr, align 4
  %"control value 9.221" = alloca ptr, align 4
  %"control value 9.222" = alloca ptr, align 4
  %"control value 9.223" = alloca ptr, align 4
  %"control value 9.224" = alloca i32, align 4
  %"control value 9.225" = alloca ptr, align 4
  %"control value 9.226" = alloca ptr, align 4
  %"control value 9.227" = alloca ptr, align 4
  %"control value 9.228" = alloca ptr, align 4
  %"control value 9.229" = alloca i64, align 8
  %"control value 9.230" = alloca ptr, align 4
  %"control value 9.231" = alloca ptr, align 4
  %"control value 9.232" = alloca ptr, align 4
  %"control value 9.233" = alloca ptr, align 4
  %"control value 9.234" = alloca i64, align 8
  %"control value 9.235" = alloca ptr, align 4
  %"control value 9.236" = alloca i64, align 8
  %"control value 9.237" = alloca i32, align 4
  %"control value 9.238" = alloca i8, align 1
  %"control value 9.239" = alloca i64, align 8
  %"control value 9.240" = alloca i8, align 1
  %"control value 9.241" = alloca [24 x i8], align 8
  %"control value 9.242" = alloca ptr, align 4
  %"control value 9.243" = alloca ptr, align 4
  %"control value 9.244" = alloca ptr, align 4
  %"control value 9.245" = alloca ptr, align 4
  %"control value 9.246" = alloca ptr, align 4
  %"control value 9.247" = alloca ptr, align 4
  %"control value 9.248" = alloca i32, align 4
  %"control value 9.249" = alloca ptr, align 4
  %"control value 9.250" = alloca ptr, align 4
  %"control value 9.251" = alloca ptr, align 4
  %"control value 9.252" = alloca ptr, align 4
  %"control value 9.253" = alloca i32, align 4
  %"control value 9.254" = alloca ptr, align 4
  %"control value 9.255" = alloca ptr, align 4
  %"control value 9.256" = alloca ptr, align 4
  %"control value 9.257" = alloca ptr, align 4
  %"control value 9.258" = alloca i64, align 8
  %"control value 9.259" = alloca ptr, align 4
  %"control value 9.260" = alloca ptr, align 4
  %"control value 9.261" = alloca ptr, align 4
  %"control value 9.262" = alloca ptr, align 4
  %"control value 9.263" = alloca i64, align 8
  %"control value 9.264" = alloca ptr, align 4
  %"control value 9.265" = alloca i64, align 8
  %"control value 9.266" = alloca i32, align 4
  %"control value 9.267" = alloca i8, align 1
  %"control value 9.268" = alloca i8, align 1
  %"control value 9.269" = alloca i32, align 4
  %"control value 9.270" = alloca i8, align 1
  %"control value 9.271" = alloca i8, align 1
  %"control value 9.272" = alloca i8, align 1
  %"control value 9.273" = alloca i8, align 1
  %"control value 9.274" = alloca [24 x i8], align 8
  %"control value 9.275" = alloca ptr, align 4
  %"control value 9.276" = alloca ptr, align 4
  %"control value 9.277" = alloca ptr, align 4
  %"control value 9.278" = alloca ptr, align 4
  %"control value 9.279" = alloca ptr, align 4
  %"control value 9.280" = alloca ptr, align 4
  %"control value 9.281" = alloca i32, align 4
  %"control value 9.282" = alloca ptr, align 4
  %"control value 9.283" = alloca ptr, align 4
  %"control value 9.284" = alloca ptr, align 4
  %"control value 9.285" = alloca ptr, align 4
  %"control value 9.286" = alloca i32, align 4
  %"control value 9.287" = alloca ptr, align 4
  %"control value 9.288" = alloca ptr, align 4
  %"control value 9.289" = alloca ptr, align 4
  %"control value 9.290" = alloca ptr, align 4
  %"control value 9.291" = alloca i64, align 8
  %"control value 9.292" = alloca ptr, align 4
  %"control value 9.293" = alloca ptr, align 4
  %"control value 9.294" = alloca ptr, align 4
  %"control value 9.295" = alloca ptr, align 4
  %"control value 9.296" = alloca i64, align 8
  %"control value 9.297" = alloca ptr, align 4
  %"control value 9.298" = alloca i64, align 8
  %"control value 9.299" = alloca i32, align 4
  %"control value 9.300" = alloca i8, align 1
  %"control value 9.301" = alloca i64, align 8
  %"control value 9.302" = alloca i64, align 8
  %"control value 9.303" = alloca i64, align 8
  %"control value 9.304" = alloca i64, align 8
  %"control value 9.305" = alloca i64, align 8
  %"control value 9.306" = alloca i64, align 8
  %"control value 9.307" = alloca i32, align 4
  %"control value 9.308" = alloca i8, align 1
  %"control value 9.309" = alloca i64, align 8
  %"control value 9.310" = alloca i64, align 8
  %"control value 9.311" = alloca i64, align 8
  %"control value 9.312" = alloca i64, align 8
  %"control value 9.313" = alloca i64, align 8
  %"control value 9.314" = alloca i64, align 8
  %"control value 9.315" = alloca i32, align 4
  %"control value 9.316" = alloca i32, align 4
  %"control value 9.317" = alloca i8, align 1
  %"control value 9.318" = alloca i8, align 1
  %"control value 9.319" = alloca i32, align 4
  %"control value 9.320" = alloca i32, align 4
  %"control value 9.321" = alloca i8, align 1
  %"control value 9.322" = alloca i8, align 1
  %"control value 9.323" = alloca i64, align 8
  %"control value 9.324" = alloca i64, align 8
  %"control value 9.325" = alloca i8, align 1
  %"control value 9.326" = alloca ptr, align 4
  %"control value 9.327" = alloca [24 x i8], align 8
  %"control value 9.328" = alloca ptr, align 4
  %"control value 9.329" = alloca ptr, align 4
  %"control value 9.330" = alloca ptr, align 4
  %"control value 9.331" = alloca ptr, align 4
  %"control value 9.332" = alloca ptr, align 4
  %"control value 9.333" = alloca ptr, align 4
  %"control value 9.334" = alloca i8, align 1
  %"control value 9.335" = alloca ptr, align 4
  %"control value 9.336" = alloca ptr, align 4
  %"control value 9.337" = alloca ptr, align 4
  %"control value 9.338" = alloca ptr, align 4
  %"control value 9.339" = alloca i32, align 4
  %"control value 9.340" = alloca ptr, align 4
  %"control value 9.341" = alloca ptr, align 4
  %"control value 9.342" = alloca ptr, align 4
  %"control value 9.343" = alloca ptr, align 4
  %"control value 9.344" = alloca i64, align 8
  %"control value 9.345" = alloca ptr, align 4
  %"control value 9.346" = alloca ptr, align 4
  %"control value 9.347" = alloca ptr, align 4
  %"control value 9.348" = alloca ptr, align 4
  %"control value 9.349" = alloca i32, align 4
  %"control value 9.350" = alloca ptr, align 4
  %"control value 9.351" = alloca ptr, align 4
  %"control value 9.352" = alloca ptr, align 4
  %"control value 9.353" = alloca ptr, align 4
  %"control value 9.354" = alloca ptr, align 4
  %"control value 9.355" = alloca ptr, align 4
  %"control value 9.356" = alloca i8, align 1
  %"control value 9.357" = alloca ptr, align 4
  %"control value 9.358" = alloca ptr, align 4
  %"control value 9.359" = alloca ptr, align 4
  %"control value 9.360" = alloca ptr, align 4
  %"control value 9.361" = alloca i32, align 4
  %"control value 9.362" = alloca ptr, align 4
  %"control value 9.363" = alloca ptr, align 4
  %"control value 9.364" = alloca ptr, align 4
  %"control value 9.365" = alloca ptr, align 4
  %"control value 9.366" = alloca i64, align 8
  %"control value 9.367" = alloca ptr, align 4
  %"control value 9.368" = alloca ptr, align 4
  %"control value 9.369" = alloca ptr, align 4
  %"control value 9.370" = alloca ptr, align 4
  %"control value 9.371" = alloca i32, align 4
  %"control value 9.372" = alloca ptr, align 4
  %"control value 9.373" = alloca [24 x i8], align 8
  %"control value 9.374" = alloca ptr, align 4
  %"control value 9.375" = alloca ptr, align 4
  %"control value 9.376" = alloca ptr, align 4
  %"control value 9.377" = alloca ptr, align 4
  %"control value 9.378" = alloca ptr, align 4
  %"control value 9.379" = alloca ptr, align 4
  %"control value 9.380" = alloca i8, align 1
  %"control value 9.381" = alloca ptr, align 4
  %"control value 9.382" = alloca ptr, align 4
  %"control value 9.383" = alloca ptr, align 4
  %"control value 9.384" = alloca ptr, align 4
  %"control value 9.385" = alloca i32, align 4
  %"control value 9.386" = alloca ptr, align 4
  %"control value 9.387" = alloca ptr, align 4
  %"control value 9.388" = alloca ptr, align 4
  %"control value 9.389" = alloca ptr, align 4
  %"control value 9.390" = alloca i64, align 8
  %"control value 9.391" = alloca ptr, align 4
  %"control value 9.392" = alloca ptr, align 4
  %"control value 9.393" = alloca ptr, align 4
  %"control value 9.394" = alloca ptr, align 4
  %"control value 9.395" = alloca i32, align 4
  %"control value 9.396" = alloca ptr, align 4
  %"control value 9.397" = alloca ptr, align 4
  %"control value 9.398" = alloca ptr, align 4
  %"control value 9.399" = alloca ptr, align 4
  %"control value 9.400" = alloca ptr, align 4
  %"control value 9.401" = alloca ptr, align 4
  %"control value 9.402" = alloca i8, align 1
  %"control value 9.403" = alloca ptr, align 4
  %"control value 9.404" = alloca ptr, align 4
  %"control value 9.405" = alloca ptr, align 4
  %"control value 9.406" = alloca ptr, align 4
  %"control value 9.407" = alloca i32, align 4
  %"control value 9.408" = alloca ptr, align 4
  %"control value 9.409" = alloca ptr, align 4
  %"control value 9.410" = alloca ptr, align 4
  %"control value 9.411" = alloca ptr, align 4
  %"control value 9.412" = alloca i64, align 8
  %"control value 9.413" = alloca ptr, align 4
  %"control value 9.414" = alloca ptr, align 4
  %"control value 9.415" = alloca ptr, align 4
  %"control value 9.416" = alloca ptr, align 4
  %"control value 9.417" = alloca i32, align 4
  %"control value 9.418" = alloca ptr, align 4
  %"control value 9.419" = alloca [24 x i8], align 8
  %"control value 9.420" = alloca ptr, align 4
  %"control value 9.421" = alloca ptr, align 4
  %"control value 9.422" = alloca ptr, align 4
  %"control value 9.423" = alloca ptr, align 4
  %"control value 9.424" = alloca ptr, align 4
  %"control value 9.425" = alloca ptr, align 4
  %"control value 9.426" = alloca i8, align 1
  %"control value 9.427" = alloca ptr, align 4
  %"control value 9.428" = alloca ptr, align 4
  %"control value 9.429" = alloca ptr, align 4
  %"control value 9.430" = alloca ptr, align 4
  %"control value 9.431" = alloca i32, align 4
  %"control value 9.432" = alloca ptr, align 4
  %"control value 9.433" = alloca ptr, align 4
  %"control value 9.434" = alloca ptr, align 4
  %"control value 9.435" = alloca ptr, align 4
  %"control value 9.436" = alloca i64, align 8
  %"control value 9.437" = alloca ptr, align 4
  %"control value 9.438" = alloca ptr, align 4
  %"control value 9.439" = alloca ptr, align 4
  %"control value 9.440" = alloca ptr, align 4
  %"control value 9.441" = alloca i32, align 4
  %"control value 9.442" = alloca ptr, align 4
  %"control value 9.443" = alloca ptr, align 4
  %"control value 9.444" = alloca ptr, align 4
  %"control value 9.445" = alloca ptr, align 4
  %"control value 9.446" = alloca ptr, align 4
  %"control value 9.447" = alloca ptr, align 4
  %"control value 9.448" = alloca i8, align 1
  %"control value 9.449" = alloca ptr, align 4
  %"control value 9.450" = alloca ptr, align 4
  %"control value 9.451" = alloca ptr, align 4
  %"control value 9.452" = alloca ptr, align 4
  %"control value 9.453" = alloca i32, align 4
  %"control value 9.454" = alloca ptr, align 4
  %"control value 9.455" = alloca ptr, align 4
  %"control value 9.456" = alloca ptr, align 4
  %"control value 9.457" = alloca ptr, align 4
  %"control value 9.458" = alloca i64, align 8
  %"control value 9.459" = alloca ptr, align 4
  %"control value 9.460" = alloca ptr, align 4
  %"control value 9.461" = alloca ptr, align 4
  %"control value 9.462" = alloca ptr, align 4
  %"control value 9.463" = alloca i32, align 4
  %"control value 9.464" = alloca i64, align 8
  %"control value 9.465" = alloca i32, align 4
  %"control value 9.466" = alloca i32, align 4
  %"control value 9.467" = alloca i32, align 4
  %"control value 9.468" = alloca i64, align 8
  %"control value 9.469" = alloca i8, align 1
  %"control value 9.470" = alloca i64, align 8
  %"control value 9.471" = alloca i32, align 4
  %"control value 9.472" = alloca i64, align 8
  %"control value 9.473" = alloca i32, align 4
  %"control value 9.474" = alloca i32, align 4
  %"control value 9.475" = alloca i32, align 4
  %"control value 9.476" = alloca i64, align 8
  %"control value 9.477" = alloca i8, align 1
  %"control value 9.478" = alloca i64, align 8
  %"control value 9.479" = alloca i32, align 4
  %"control value 9.480" = alloca i32, align 4
  %"control value 9.481" = alloca i32, align 4
  %"control value 9.482" = alloca i32, align 4
  %"control value 9.483" = alloca i32, align 4
  %"control value 9.484" = alloca i64, align 8
  %"control value 9.485" = alloca i8, align 1
  %"control value 9.486" = alloca i8, align 1
  %"control value 9.487" = alloca i8, align 1
  %"control value 9.488" = alloca i64, align 8
  %"control value 9.489" = alloca i64, align 8
  %"control value 9.490" = alloca i64, align 8
  %"control value 9.491" = alloca i64, align 8
  %"control value 9.492" = alloca i64, align 8
  %"control value 9.493" = alloca i64, align 8
  %"control value 9.494" = alloca i64, align 8
  %"control value 9.495" = alloca i64, align 8
  %"control value 9.496" = alloca i8, align 1
  %"control value 9.497" = alloca i8, align 1
  %"control value 9.498" = alloca i32, align 4
  %"control value 9.499" = alloca i64, align 8
  %"control value 9.500" = alloca [24 x i8], align 8
  %"control value 9.501" = alloca ptr, align 4
  %"control value 9.502" = alloca ptr, align 4
  %"control value 9.503" = alloca ptr, align 4
  %"control value 9.504" = alloca ptr, align 4
  %"control value 9.505" = alloca ptr, align 4
  %"control value 9.506" = alloca ptr, align 4
  %"control value 9.507" = alloca i32, align 4
  %"control value 9.508" = alloca ptr, align 4
  %"control value 9.509" = alloca ptr, align 4
  %"control value 9.510" = alloca ptr, align 4
  %"control value 9.511" = alloca ptr, align 4
  %"control value 9.512" = alloca i32, align 4
  %"control value 9.513" = alloca ptr, align 4
  %"control value 9.514" = alloca ptr, align 4
  %"control value 9.515" = alloca ptr, align 4
  %"control value 9.516" = alloca ptr, align 4
  %"control value 9.517" = alloca i64, align 8
  %"control value 9.518" = alloca ptr, align 4
  %"control value 9.519" = alloca ptr, align 4
  %"control value 9.520" = alloca ptr, align 4
  %"control value 9.521" = alloca ptr, align 4
  %"control value 9.522" = alloca i64, align 8
  %"control value 9.523" = alloca ptr, align 4
  %"control value 9.524" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store ptr %2, ptr %"aggregate value 9.0", align 1
  store ptr %layout, ptr %"control value 9.0", align 1
  %3 = load ptr, ptr %"aggregate value 9.0", align 1
  store ptr %3, ptr %"control value 9.2", align 1
  store ptr %"control value 9.1", ptr %"control value 9.3", align 1
  %4 = load ptr, ptr %"control value 9.2", align 1
  store ptr %4, ptr %"control value 9.4", align 1
  %5 = load ptr, ptr %"control value 9.3", align 1
  store ptr %5, ptr %"control value 9.5", align 1
  %6 = load ptr, ptr %"control value 9.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 9.6", align 1
  %8 = load ptr, ptr %"control value 9.4", align 1
  store ptr %8, ptr %"control value 9.7", align 1
  %9 = load ptr, ptr %"control value 9.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 9.8", align 1
  %11 = load ptr, ptr %"control value 9.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 9.9", align 1
  %13 = load ptr, ptr %"control value 9.6", align 1
  %14 = load i32, ptr %"control value 9.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 9.3", align 1
  store ptr %15, ptr %"control value 9.10", align 1
  %16 = load ptr, ptr %"control value 9.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 9.11", align 1
  %18 = load ptr, ptr %"control value 9.4", align 1
  store ptr %18, ptr %"control value 9.12", align 1
  %19 = load ptr, ptr %"control value 9.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 9.13", align 1
  %21 = load ptr, ptr %"control value 9.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 9.14", align 1
  %23 = load ptr, ptr %"control value 9.11", align 1
  %24 = load i32, ptr %"control value 9.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 9.3", align 1
  store ptr %25, ptr %"control value 9.15", align 1
  %26 = load ptr, ptr %"control value 9.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 9.16", align 1
  %28 = load ptr, ptr %"control value 9.4", align 1
  store ptr %28, ptr %"control value 9.17", align 1
  %29 = load ptr, ptr %"control value 9.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 9.18", align 1
  %31 = load ptr, ptr %"control value 9.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 9.19", align 1
  %33 = load ptr, ptr %"control value 9.16", align 1
  %34 = load i64, ptr %"control value 9.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 9.3", align 1
  store ptr %35, ptr %"control value 9.20", align 1
  %36 = load ptr, ptr %"control value 9.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 9.21", align 1
  %38 = load ptr, ptr %"control value 9.4", align 1
  store ptr %38, ptr %"control value 9.22", align 1
  %39 = load ptr, ptr %"control value 9.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 9.23", align 1
  %41 = load ptr, ptr %"control value 9.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 9.24", align 1
  %43 = load ptr, ptr %"control value 9.21", align 1
  %44 = load i64, ptr %"control value 9.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 9.0", align 1
  store ptr %45, ptr %"control value 9.25", align 1
  store ptr %"control value 9.1", ptr %"control value 9.26", align 1
  %46 = load ptr, ptr %"control value 9.25", align 1
  store ptr %46, ptr %"control value 9.27", align 1
  %47 = load ptr, ptr %"control value 9.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 9.28", align 1
  %49 = load ptr, ptr %"control value 9.26", align 1
  store ptr %49, ptr %"control value 9.29", align 1
  %50 = load ptr, ptr %"control value 9.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 9.30", align 1
  %52 = load ptr, ptr %"control value 9.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 9.31", align 1
  %54 = load ptr, ptr %"control value 9.28", align 1
  %55 = load i32, ptr %"control value 9.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 9.25", align 1
  store ptr %56, ptr %"control value 9.32", align 1
  %57 = load ptr, ptr %"control value 9.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 9.33", align 1
  %59 = load ptr, ptr %"control value 9.26", align 1
  store ptr %59, ptr %"control value 9.34", align 1
  %60 = load ptr, ptr %"control value 9.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 9.35", align 1
  %62 = load ptr, ptr %"control value 9.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 9.36", align 1
  %64 = load ptr, ptr %"control value 9.33", align 1
  %65 = load i32, ptr %"control value 9.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 9.25", align 1
  store ptr %66, ptr %"control value 9.37", align 1
  %67 = load ptr, ptr %"control value 9.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 9.38", align 1
  %69 = load ptr, ptr %"control value 9.26", align 1
  store ptr %69, ptr %"control value 9.39", align 1
  %70 = load ptr, ptr %"control value 9.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 9.40", align 1
  %72 = load ptr, ptr %"control value 9.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 9.41", align 1
  %74 = load ptr, ptr %"control value 9.38", align 1
  %75 = load i64, ptr %"control value 9.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 9.25", align 1
  store ptr %76, ptr %"control value 9.42", align 1
  %77 = load ptr, ptr %"control value 9.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 9.43", align 1
  %79 = load ptr, ptr %"control value 9.26", align 1
  store ptr %79, ptr %"control value 9.44", align 1
  %80 = load ptr, ptr %"control value 9.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 9.45", align 1
  %82 = load ptr, ptr %"control value 9.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 9.46", align 1
  %84 = load ptr, ptr %"control value 9.43", align 1
  %85 = load i64, ptr %"control value 9.46", align 1
  store i64 %85, ptr %84, align 1
  store ptr %left, ptr %"control value 9.47", align 1
  %86 = load i64, ptr %a, align 1
  store i64 %86, ptr %"control value 9.49", align 1
  store ptr %"control value 9.50", ptr %"control value 9.51", align 1
  store ptr %layout, ptr %"control value 9.52", align 1
  %87 = load ptr, ptr %"control value 9.51", align 1
  store ptr %87, ptr %"control value 9.53", align 1
  %88 = load ptr, ptr %"control value 9.53", align 1
  %89 = getelementptr i8, ptr %88, i32 0
  store ptr %89, ptr %"control value 9.54", align 1
  %90 = load ptr, ptr %"control value 9.52", align 1
  store ptr %90, ptr %"control value 9.55", align 1
  %91 = load ptr, ptr %"control value 9.55", align 1
  %92 = getelementptr i8, ptr %91, i32 0
  store ptr %92, ptr %"control value 9.56", align 1
  %93 = load ptr, ptr %"control value 9.56", align 1
  %94 = load i32, ptr %93, align 1
  store i32 %94, ptr %"control value 9.57", align 1
  %95 = load ptr, ptr %"control value 9.54", align 1
  %96 = load i32, ptr %"control value 9.57", align 1
  store i32 %96, ptr %95, align 1
  %97 = load ptr, ptr %"control value 9.51", align 1
  store ptr %97, ptr %"control value 9.58", align 1
  %98 = load ptr, ptr %"control value 9.58", align 1
  %99 = getelementptr i8, ptr %98, i32 4
  store ptr %99, ptr %"control value 9.59", align 1
  %100 = load ptr, ptr %"control value 9.52", align 1
  store ptr %100, ptr %"control value 9.60", align 1
  %101 = load ptr, ptr %"control value 9.60", align 1
  %102 = getelementptr i8, ptr %101, i32 4
  store ptr %102, ptr %"control value 9.61", align 1
  %103 = load ptr, ptr %"control value 9.61", align 1
  %104 = load i32, ptr %103, align 1
  store i32 %104, ptr %"control value 9.62", align 1
  %105 = load ptr, ptr %"control value 9.59", align 1
  %106 = load i32, ptr %"control value 9.62", align 1
  store i32 %106, ptr %105, align 1
  %107 = load ptr, ptr %"control value 9.51", align 1
  store ptr %107, ptr %"control value 9.63", align 1
  %108 = load ptr, ptr %"control value 9.63", align 1
  %109 = getelementptr i8, ptr %108, i32 8
  store ptr %109, ptr %"control value 9.64", align 1
  %110 = load ptr, ptr %"control value 9.52", align 1
  store ptr %110, ptr %"control value 9.65", align 1
  %111 = load ptr, ptr %"control value 9.65", align 1
  %112 = getelementptr i8, ptr %111, i32 8
  store ptr %112, ptr %"control value 9.66", align 1
  %113 = load ptr, ptr %"control value 9.66", align 1
  %114 = load i64, ptr %113, align 1
  store i64 %114, ptr %"control value 9.67", align 1
  %115 = load ptr, ptr %"control value 9.64", align 1
  %116 = load i64, ptr %"control value 9.67", align 1
  store i64 %116, ptr %115, align 1
  %117 = load ptr, ptr %"control value 9.51", align 1
  store ptr %117, ptr %"control value 9.68", align 1
  %118 = load ptr, ptr %"control value 9.68", align 1
  %119 = getelementptr i8, ptr %118, i32 16
  store ptr %119, ptr %"control value 9.69", align 1
  %120 = load ptr, ptr %"control value 9.52", align 1
  store ptr %120, ptr %"control value 9.70", align 1
  %121 = load ptr, ptr %"control value 9.70", align 1
  %122 = getelementptr i8, ptr %121, i32 16
  store ptr %122, ptr %"control value 9.71", align 1
  %123 = load ptr, ptr %"control value 9.71", align 1
  %124 = load i64, ptr %123, align 1
  store i64 %124, ptr %"control value 9.72", align 1
  %125 = load ptr, ptr %"control value 9.69", align 1
  %126 = load i64, ptr %"control value 9.72", align 1
  store i64 %126, ptr %125, align 1
  store ptr %"control value 9.50", ptr %"control value 9.73", align 1
  store ptr %"control value 9.48", ptr %"control value 9.74", align 1
  %127 = load i64, ptr %"control value 9.49", align 1
  %128 = load ptr, ptr %"control value 9.73", align 1
  %129 = load ptr, ptr %"control value 9.74", align 1
  call void @tower.fn.float_unpack(i64 %127, ptr %128, ptr %129)
  %130 = load ptr, ptr %"control value 9.47", align 1
  store ptr %130, ptr %"control value 9.75", align 1
  store ptr %"control value 9.48", ptr %"control value 9.76", align 1
  %131 = load ptr, ptr %"control value 9.75", align 1
  store ptr %131, ptr %"control value 9.77", align 1
  %132 = load ptr, ptr %"control value 9.77", align 1
  %133 = getelementptr i8, ptr %132, i32 0
  store ptr %133, ptr %"control value 9.78", align 1
  %134 = load ptr, ptr %"control value 9.76", align 1
  store ptr %134, ptr %"control value 9.79", align 1
  %135 = load ptr, ptr %"control value 9.79", align 1
  %136 = getelementptr i8, ptr %135, i32 0
  store ptr %136, ptr %"control value 9.80", align 1
  %137 = load ptr, ptr %"control value 9.80", align 1
  %138 = load i8, ptr %137, align 1
  store i8 %138, ptr %"control value 9.81", align 1
  %139 = load ptr, ptr %"control value 9.78", align 1
  %140 = load i8, ptr %"control value 9.81", align 1
  store i8 %140, ptr %139, align 1
  %141 = load ptr, ptr %"control value 9.75", align 1
  store ptr %141, ptr %"control value 9.82", align 1
  %142 = load ptr, ptr %"control value 9.82", align 1
  %143 = getelementptr i8, ptr %142, i32 4
  store ptr %143, ptr %"control value 9.83", align 1
  %144 = load ptr, ptr %"control value 9.76", align 1
  store ptr %144, ptr %"control value 9.84", align 1
  %145 = load ptr, ptr %"control value 9.84", align 1
  %146 = getelementptr i8, ptr %145, i32 4
  store ptr %146, ptr %"control value 9.85", align 1
  %147 = load ptr, ptr %"control value 9.85", align 1
  %148 = load i32, ptr %147, align 1
  store i32 %148, ptr %"control value 9.86", align 1
  %149 = load ptr, ptr %"control value 9.83", align 1
  %150 = load i32, ptr %"control value 9.86", align 1
  store i32 %150, ptr %149, align 1
  %151 = load ptr, ptr %"control value 9.75", align 1
  store ptr %151, ptr %"control value 9.87", align 1
  %152 = load ptr, ptr %"control value 9.87", align 1
  %153 = getelementptr i8, ptr %152, i32 8
  store ptr %153, ptr %"control value 9.88", align 1
  %154 = load ptr, ptr %"control value 9.76", align 1
  store ptr %154, ptr %"control value 9.89", align 1
  %155 = load ptr, ptr %"control value 9.89", align 1
  %156 = getelementptr i8, ptr %155, i32 8
  store ptr %156, ptr %"control value 9.90", align 1
  %157 = load ptr, ptr %"control value 9.90", align 1
  %158 = load i64, ptr %157, align 1
  store i64 %158, ptr %"control value 9.91", align 1
  %159 = load ptr, ptr %"control value 9.88", align 1
  %160 = load i64, ptr %"control value 9.91", align 1
  store i64 %160, ptr %159, align 1
  %161 = load ptr, ptr %"control value 9.75", align 1
  store ptr %161, ptr %"control value 9.92", align 1
  %162 = load ptr, ptr %"control value 9.92", align 1
  %163 = getelementptr i8, ptr %162, i32 16
  store ptr %163, ptr %"control value 9.93", align 1
  %164 = load ptr, ptr %"control value 9.76", align 1
  store ptr %164, ptr %"control value 9.94", align 1
  %165 = load ptr, ptr %"control value 9.94", align 1
  %166 = getelementptr i8, ptr %165, i32 16
  store ptr %166, ptr %"control value 9.95", align 1
  %167 = load ptr, ptr %"control value 9.95", align 1
  %168 = load i32, ptr %167, align 1
  store i32 %168, ptr %"control value 9.96", align 1
  %169 = load ptr, ptr %"control value 9.93", align 1
  %170 = load i32, ptr %"control value 9.96", align 1
  store i32 %170, ptr %169, align 1
  store ptr %right, ptr %"control value 9.97", align 1
  %171 = load i64, ptr %b, align 1
  store i64 %171, ptr %"control value 9.99", align 1
  store ptr %"control value 9.100", ptr %"control value 9.101", align 1
  store ptr %layout, ptr %"control value 9.102", align 1
  %172 = load ptr, ptr %"control value 9.101", align 1
  store ptr %172, ptr %"control value 9.103", align 1
  %173 = load ptr, ptr %"control value 9.103", align 1
  %174 = getelementptr i8, ptr %173, i32 0
  store ptr %174, ptr %"control value 9.104", align 1
  %175 = load ptr, ptr %"control value 9.102", align 1
  store ptr %175, ptr %"control value 9.105", align 1
  %176 = load ptr, ptr %"control value 9.105", align 1
  %177 = getelementptr i8, ptr %176, i32 0
  store ptr %177, ptr %"control value 9.106", align 1
  %178 = load ptr, ptr %"control value 9.106", align 1
  %179 = load i32, ptr %178, align 1
  store i32 %179, ptr %"control value 9.107", align 1
  %180 = load ptr, ptr %"control value 9.104", align 1
  %181 = load i32, ptr %"control value 9.107", align 1
  store i32 %181, ptr %180, align 1
  %182 = load ptr, ptr %"control value 9.101", align 1
  store ptr %182, ptr %"control value 9.108", align 1
  %183 = load ptr, ptr %"control value 9.108", align 1
  %184 = getelementptr i8, ptr %183, i32 4
  store ptr %184, ptr %"control value 9.109", align 1
  %185 = load ptr, ptr %"control value 9.102", align 1
  store ptr %185, ptr %"control value 9.110", align 1
  %186 = load ptr, ptr %"control value 9.110", align 1
  %187 = getelementptr i8, ptr %186, i32 4
  store ptr %187, ptr %"control value 9.111", align 1
  %188 = load ptr, ptr %"control value 9.111", align 1
  %189 = load i32, ptr %188, align 1
  store i32 %189, ptr %"control value 9.112", align 1
  %190 = load ptr, ptr %"control value 9.109", align 1
  %191 = load i32, ptr %"control value 9.112", align 1
  store i32 %191, ptr %190, align 1
  %192 = load ptr, ptr %"control value 9.101", align 1
  store ptr %192, ptr %"control value 9.113", align 1
  %193 = load ptr, ptr %"control value 9.113", align 1
  %194 = getelementptr i8, ptr %193, i32 8
  store ptr %194, ptr %"control value 9.114", align 1
  %195 = load ptr, ptr %"control value 9.102", align 1
  store ptr %195, ptr %"control value 9.115", align 1
  %196 = load ptr, ptr %"control value 9.115", align 1
  %197 = getelementptr i8, ptr %196, i32 8
  store ptr %197, ptr %"control value 9.116", align 1
  %198 = load ptr, ptr %"control value 9.116", align 1
  %199 = load i64, ptr %198, align 1
  store i64 %199, ptr %"control value 9.117", align 1
  %200 = load ptr, ptr %"control value 9.114", align 1
  %201 = load i64, ptr %"control value 9.117", align 1
  store i64 %201, ptr %200, align 1
  %202 = load ptr, ptr %"control value 9.101", align 1
  store ptr %202, ptr %"control value 9.118", align 1
  %203 = load ptr, ptr %"control value 9.118", align 1
  %204 = getelementptr i8, ptr %203, i32 16
  store ptr %204, ptr %"control value 9.119", align 1
  %205 = load ptr, ptr %"control value 9.102", align 1
  store ptr %205, ptr %"control value 9.120", align 1
  %206 = load ptr, ptr %"control value 9.120", align 1
  %207 = getelementptr i8, ptr %206, i32 16
  store ptr %207, ptr %"control value 9.121", align 1
  %208 = load ptr, ptr %"control value 9.121", align 1
  %209 = load i64, ptr %208, align 1
  store i64 %209, ptr %"control value 9.122", align 1
  %210 = load ptr, ptr %"control value 9.119", align 1
  %211 = load i64, ptr %"control value 9.122", align 1
  store i64 %211, ptr %210, align 1
  store ptr %"control value 9.100", ptr %"control value 9.123", align 1
  store ptr %"control value 9.98", ptr %"control value 9.124", align 1
  %212 = load i64, ptr %"control value 9.99", align 1
  %213 = load ptr, ptr %"control value 9.123", align 1
  %214 = load ptr, ptr %"control value 9.124", align 1
  call void @tower.fn.float_unpack(i64 %212, ptr %213, ptr %214)
  %215 = load ptr, ptr %"control value 9.97", align 1
  store ptr %215, ptr %"control value 9.125", align 1
  store ptr %"control value 9.98", ptr %"control value 9.126", align 1
  %216 = load ptr, ptr %"control value 9.125", align 1
  store ptr %216, ptr %"control value 9.127", align 1
  %217 = load ptr, ptr %"control value 9.127", align 1
  %218 = getelementptr i8, ptr %217, i32 0
  store ptr %218, ptr %"control value 9.128", align 1
  %219 = load ptr, ptr %"control value 9.126", align 1
  store ptr %219, ptr %"control value 9.129", align 1
  %220 = load ptr, ptr %"control value 9.129", align 1
  %221 = getelementptr i8, ptr %220, i32 0
  store ptr %221, ptr %"control value 9.130", align 1
  %222 = load ptr, ptr %"control value 9.130", align 1
  %223 = load i8, ptr %222, align 1
  store i8 %223, ptr %"control value 9.131", align 1
  %224 = load ptr, ptr %"control value 9.128", align 1
  %225 = load i8, ptr %"control value 9.131", align 1
  store i8 %225, ptr %224, align 1
  %226 = load ptr, ptr %"control value 9.125", align 1
  store ptr %226, ptr %"control value 9.132", align 1
  %227 = load ptr, ptr %"control value 9.132", align 1
  %228 = getelementptr i8, ptr %227, i32 4
  store ptr %228, ptr %"control value 9.133", align 1
  %229 = load ptr, ptr %"control value 9.126", align 1
  store ptr %229, ptr %"control value 9.134", align 1
  %230 = load ptr, ptr %"control value 9.134", align 1
  %231 = getelementptr i8, ptr %230, i32 4
  store ptr %231, ptr %"control value 9.135", align 1
  %232 = load ptr, ptr %"control value 9.135", align 1
  %233 = load i32, ptr %232, align 1
  store i32 %233, ptr %"control value 9.136", align 1
  %234 = load ptr, ptr %"control value 9.133", align 1
  %235 = load i32, ptr %"control value 9.136", align 1
  store i32 %235, ptr %234, align 1
  %236 = load ptr, ptr %"control value 9.125", align 1
  store ptr %236, ptr %"control value 9.137", align 1
  %237 = load ptr, ptr %"control value 9.137", align 1
  %238 = getelementptr i8, ptr %237, i32 8
  store ptr %238, ptr %"control value 9.138", align 1
  %239 = load ptr, ptr %"control value 9.126", align 1
  store ptr %239, ptr %"control value 9.139", align 1
  %240 = load ptr, ptr %"control value 9.139", align 1
  %241 = getelementptr i8, ptr %240, i32 8
  store ptr %241, ptr %"control value 9.140", align 1
  %242 = load ptr, ptr %"control value 9.140", align 1
  %243 = load i64, ptr %242, align 1
  store i64 %243, ptr %"control value 9.141", align 1
  %244 = load ptr, ptr %"control value 9.138", align 1
  %245 = load i64, ptr %"control value 9.141", align 1
  store i64 %245, ptr %244, align 1
  %246 = load ptr, ptr %"control value 9.125", align 1
  store ptr %246, ptr %"control value 9.142", align 1
  %247 = load ptr, ptr %"control value 9.142", align 1
  %248 = getelementptr i8, ptr %247, i32 16
  store ptr %248, ptr %"control value 9.143", align 1
  %249 = load ptr, ptr %"control value 9.126", align 1
  store ptr %249, ptr %"control value 9.144", align 1
  %250 = load ptr, ptr %"control value 9.144", align 1
  %251 = getelementptr i8, ptr %250, i32 16
  store ptr %251, ptr %"control value 9.145", align 1
  %252 = load ptr, ptr %"control value 9.145", align 1
  %253 = load i32, ptr %252, align 1
  store i32 %253, ptr %"control value 9.146", align 1
  %254 = load ptr, ptr %"control value 9.143", align 1
  %255 = load i32, ptr %"control value 9.146", align 1
  store i32 %255, ptr %254, align 1
  %256 = getelementptr i8, ptr %left, i32 4
  %257 = load i32, ptr %256, align 1
  store i32 %257, ptr %"control value 9.147", align 1
  %258 = load i32, ptr %"control value 9.147", align 1
  %259 = icmp eq i32 %258, 3
  %260 = zext i1 %259 to i8
  store i8 %260, ptr %"control value 9.148", align 1
  %261 = load i8, ptr %"control value 9.148", align 1
  store i8 %261, ptr %"control value 9.149", align 1
  %262 = load i8, ptr %"control value 9.148", align 1
  %263 = icmp ne i8 %262, 0
  br i1 %263, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %264 = getelementptr i8, ptr %right, i32 4
  %265 = load i32, ptr %264, align 1
  store i32 %265, ptr %"control value 9.150", align 1
  %266 = load i32, ptr %"control value 9.150", align 1
  %267 = icmp eq i32 %266, 3
  %268 = zext i1 %267 to i8
  store i8 %268, ptr %"control value 9.151", align 1
  %269 = load i8, ptr %"control value 9.151", align 1
  store i8 %269, ptr %"control value 9.149", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %270 = load i8, ptr %"control value 9.149", align 1
  %271 = icmp ne i8 %270, 0
  br i1 %271, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  store ptr %"control value 9.152", ptr %"control value 9.153", align 1
  store ptr %layout, ptr %"control value 9.154", align 1
  %272 = load ptr, ptr %"control value 9.153", align 1
  store ptr %272, ptr %"control value 9.155", align 1
  %273 = load ptr, ptr %"control value 9.155", align 1
  %274 = getelementptr i8, ptr %273, i32 0
  store ptr %274, ptr %"control value 9.156", align 1
  %275 = load ptr, ptr %"control value 9.154", align 1
  store ptr %275, ptr %"control value 9.157", align 1
  %276 = load ptr, ptr %"control value 9.157", align 1
  %277 = getelementptr i8, ptr %276, i32 0
  store ptr %277, ptr %"control value 9.158", align 1
  %278 = load ptr, ptr %"control value 9.158", align 1
  %279 = load i32, ptr %278, align 1
  store i32 %279, ptr %"control value 9.159", align 1
  %280 = load ptr, ptr %"control value 9.156", align 1
  %281 = load i32, ptr %"control value 9.159", align 1
  store i32 %281, ptr %280, align 1
  %282 = load ptr, ptr %"control value 9.153", align 1
  store ptr %282, ptr %"control value 9.160", align 1
  %283 = load ptr, ptr %"control value 9.160", align 1
  %284 = getelementptr i8, ptr %283, i32 4
  store ptr %284, ptr %"control value 9.161", align 1
  %285 = load ptr, ptr %"control value 9.154", align 1
  store ptr %285, ptr %"control value 9.162", align 1
  %286 = load ptr, ptr %"control value 9.162", align 1
  %287 = getelementptr i8, ptr %286, i32 4
  store ptr %287, ptr %"control value 9.163", align 1
  %288 = load ptr, ptr %"control value 9.163", align 1
  %289 = load i32, ptr %288, align 1
  store i32 %289, ptr %"control value 9.164", align 1
  %290 = load ptr, ptr %"control value 9.161", align 1
  %291 = load i32, ptr %"control value 9.164", align 1
  store i32 %291, ptr %290, align 1
  %292 = load ptr, ptr %"control value 9.153", align 1
  store ptr %292, ptr %"control value 9.165", align 1
  %293 = load ptr, ptr %"control value 9.165", align 1
  %294 = getelementptr i8, ptr %293, i32 8
  store ptr %294, ptr %"control value 9.166", align 1
  %295 = load ptr, ptr %"control value 9.154", align 1
  store ptr %295, ptr %"control value 9.167", align 1
  %296 = load ptr, ptr %"control value 9.167", align 1
  %297 = getelementptr i8, ptr %296, i32 8
  store ptr %297, ptr %"control value 9.168", align 1
  %298 = load ptr, ptr %"control value 9.168", align 1
  %299 = load i64, ptr %298, align 1
  store i64 %299, ptr %"control value 9.169", align 1
  %300 = load ptr, ptr %"control value 9.166", align 1
  %301 = load i64, ptr %"control value 9.169", align 1
  store i64 %301, ptr %300, align 1
  %302 = load ptr, ptr %"control value 9.153", align 1
  store ptr %302, ptr %"control value 9.170", align 1
  %303 = load ptr, ptr %"control value 9.170", align 1
  %304 = getelementptr i8, ptr %303, i32 16
  store ptr %304, ptr %"control value 9.171", align 1
  %305 = load ptr, ptr %"control value 9.154", align 1
  store ptr %305, ptr %"control value 9.172", align 1
  %306 = load ptr, ptr %"control value 9.172", align 1
  %307 = getelementptr i8, ptr %306, i32 16
  store ptr %307, ptr %"control value 9.173", align 1
  %308 = load ptr, ptr %"control value 9.173", align 1
  %309 = load i64, ptr %308, align 1
  store i64 %309, ptr %"control value 9.174", align 1
  %310 = load ptr, ptr %"control value 9.171", align 1
  %311 = load i64, ptr %"control value 9.174", align 1
  store i64 %311, ptr %310, align 1
  store ptr %"control value 9.152", ptr %"control value 9.175", align 1
  %312 = load ptr, ptr %"control value 9.175", align 1
  %313 = call i64 @tower.fn.float_nan(ptr %312)
  store i64 %313, ptr %"control value 9.176", align 1
  %314 = load i64, ptr %"control value 9.176", align 1
  ret i64 %314

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %315 = getelementptr i8, ptr %left, i32 4
  %316 = load i32, ptr %315, align 1
  store i32 %316, ptr %"control value 9.177", align 1
  %317 = load i32, ptr %"control value 9.177", align 1
  %318 = icmp eq i32 %317, 2
  %319 = zext i1 %318 to i8
  store i8 %319, ptr %"control value 9.178", align 1
  %320 = load i8, ptr %"control value 9.178", align 1
  %321 = icmp ne i8 %320, 0
  br i1 %321, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %322 = getelementptr i8, ptr %right, i32 4
  %323 = load i32, ptr %322, align 1
  store i32 %323, ptr %"control value 9.179", align 1
  %324 = load i32, ptr %"control value 9.179", align 1
  %325 = icmp eq i32 %324, 2
  %326 = zext i1 %325 to i8
  store i8 %326, ptr %"control value 9.180", align 1
  %327 = load i8, ptr %"control value 9.180", align 1
  store i8 %327, ptr %"control value 9.181", align 1
  %328 = load i8, ptr %"control value 9.180", align 1
  %329 = icmp ne i8 %328, 0
  br i1 %329, label %if.body7, label %if.else8

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %330 = getelementptr i8, ptr %right, i32 4
  %331 = load i32, ptr %330, align 1
  store i32 %331, ptr %"control value 9.237", align 1
  %332 = load i32, ptr %"control value 9.237", align 1
  %333 = icmp eq i32 %332, 2
  %334 = zext i1 %333 to i8
  store i8 %334, ptr %"control value 9.238", align 1
  %335 = load i8, ptr %"control value 9.238", align 1
  %336 = icmp ne i8 %335, 0
  br i1 %336, label %if.body13, label %if.else14

if.body7:                                         ; preds = %if.body4
  %337 = getelementptr i8, ptr %left, i32 0
  %338 = load i8, ptr %337, align 1
  store i8 %338, ptr %"control value 9.182", align 1
  %339 = getelementptr i8, ptr %right, i32 0
  %340 = load i8, ptr %339, align 1
  store i8 %340, ptr %"control value 9.183", align 1
  %341 = load i8, ptr %"control value 9.182", align 1
  %342 = load i8, ptr %"control value 9.183", align 1
  %343 = icmp ne i8 %341, %342
  %344 = zext i1 %343 to i8
  store i8 %344, ptr %"control value 9.184", align 1
  %345 = load i8, ptr %"control value 9.184", align 1
  store i8 %345, ptr %"control value 9.181", align 1
  br label %if.end9

if.else8:                                         ; preds = %if.body4
  br label %if.end9

if.end9:                                          ; preds = %if.else8, %if.body7
  %346 = load i8, ptr %"control value 9.181", align 1
  %347 = icmp ne i8 %346, 0
  br i1 %347, label %if.body10, label %if.else11

if.body10:                                        ; preds = %if.end9
  store ptr %"control value 9.185", ptr %"control value 9.186", align 1
  store ptr %layout, ptr %"control value 9.187", align 1
  %348 = load ptr, ptr %"control value 9.186", align 1
  store ptr %348, ptr %"control value 9.188", align 1
  %349 = load ptr, ptr %"control value 9.188", align 1
  %350 = getelementptr i8, ptr %349, i32 0
  store ptr %350, ptr %"control value 9.189", align 1
  %351 = load ptr, ptr %"control value 9.187", align 1
  store ptr %351, ptr %"control value 9.190", align 1
  %352 = load ptr, ptr %"control value 9.190", align 1
  %353 = getelementptr i8, ptr %352, i32 0
  store ptr %353, ptr %"control value 9.191", align 1
  %354 = load ptr, ptr %"control value 9.191", align 1
  %355 = load i32, ptr %354, align 1
  store i32 %355, ptr %"control value 9.192", align 1
  %356 = load ptr, ptr %"control value 9.189", align 1
  %357 = load i32, ptr %"control value 9.192", align 1
  store i32 %357, ptr %356, align 1
  %358 = load ptr, ptr %"control value 9.186", align 1
  store ptr %358, ptr %"control value 9.193", align 1
  %359 = load ptr, ptr %"control value 9.193", align 1
  %360 = getelementptr i8, ptr %359, i32 4
  store ptr %360, ptr %"control value 9.194", align 1
  %361 = load ptr, ptr %"control value 9.187", align 1
  store ptr %361, ptr %"control value 9.195", align 1
  %362 = load ptr, ptr %"control value 9.195", align 1
  %363 = getelementptr i8, ptr %362, i32 4
  store ptr %363, ptr %"control value 9.196", align 1
  %364 = load ptr, ptr %"control value 9.196", align 1
  %365 = load i32, ptr %364, align 1
  store i32 %365, ptr %"control value 9.197", align 1
  %366 = load ptr, ptr %"control value 9.194", align 1
  %367 = load i32, ptr %"control value 9.197", align 1
  store i32 %367, ptr %366, align 1
  %368 = load ptr, ptr %"control value 9.186", align 1
  store ptr %368, ptr %"control value 9.198", align 1
  %369 = load ptr, ptr %"control value 9.198", align 1
  %370 = getelementptr i8, ptr %369, i32 8
  store ptr %370, ptr %"control value 9.199", align 1
  %371 = load ptr, ptr %"control value 9.187", align 1
  store ptr %371, ptr %"control value 9.200", align 1
  %372 = load ptr, ptr %"control value 9.200", align 1
  %373 = getelementptr i8, ptr %372, i32 8
  store ptr %373, ptr %"control value 9.201", align 1
  %374 = load ptr, ptr %"control value 9.201", align 1
  %375 = load i64, ptr %374, align 1
  store i64 %375, ptr %"control value 9.202", align 1
  %376 = load ptr, ptr %"control value 9.199", align 1
  %377 = load i64, ptr %"control value 9.202", align 1
  store i64 %377, ptr %376, align 1
  %378 = load ptr, ptr %"control value 9.186", align 1
  store ptr %378, ptr %"control value 9.203", align 1
  %379 = load ptr, ptr %"control value 9.203", align 1
  %380 = getelementptr i8, ptr %379, i32 16
  store ptr %380, ptr %"control value 9.204", align 1
  %381 = load ptr, ptr %"control value 9.187", align 1
  store ptr %381, ptr %"control value 9.205", align 1
  %382 = load ptr, ptr %"control value 9.205", align 1
  %383 = getelementptr i8, ptr %382, i32 16
  store ptr %383, ptr %"control value 9.206", align 1
  %384 = load ptr, ptr %"control value 9.206", align 1
  %385 = load i64, ptr %384, align 1
  store i64 %385, ptr %"control value 9.207", align 1
  %386 = load ptr, ptr %"control value 9.204", align 1
  %387 = load i64, ptr %"control value 9.207", align 1
  store i64 %387, ptr %386, align 1
  store ptr %"control value 9.185", ptr %"control value 9.208", align 1
  %388 = load ptr, ptr %"control value 9.208", align 1
  %389 = call i64 @tower.fn.float_nan(ptr %388)
  store i64 %389, ptr %"control value 9.209", align 1
  %390 = load i64, ptr %"control value 9.209", align 1
  ret i64 %390

if.else11:                                        ; preds = %if.end9
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %391 = getelementptr i8, ptr %layout, i32 16
  %392 = load i64, ptr %391, align 1
  store i64 %392, ptr %"control value 9.210", align 1
  %393 = getelementptr i8, ptr %left, i32 0
  %394 = load i8, ptr %393, align 1
  store i8 %394, ptr %"control value 9.211", align 1
  store ptr %"control value 9.212", ptr %"control value 9.213", align 1
  store ptr %layout, ptr %"control value 9.214", align 1
  %395 = load ptr, ptr %"control value 9.213", align 1
  store ptr %395, ptr %"control value 9.215", align 1
  %396 = load ptr, ptr %"control value 9.215", align 1
  %397 = getelementptr i8, ptr %396, i32 0
  store ptr %397, ptr %"control value 9.216", align 1
  %398 = load ptr, ptr %"control value 9.214", align 1
  store ptr %398, ptr %"control value 9.217", align 1
  %399 = load ptr, ptr %"control value 9.217", align 1
  %400 = getelementptr i8, ptr %399, i32 0
  store ptr %400, ptr %"control value 9.218", align 1
  %401 = load ptr, ptr %"control value 9.218", align 1
  %402 = load i32, ptr %401, align 1
  store i32 %402, ptr %"control value 9.219", align 1
  %403 = load ptr, ptr %"control value 9.216", align 1
  %404 = load i32, ptr %"control value 9.219", align 1
  store i32 %404, ptr %403, align 1
  %405 = load ptr, ptr %"control value 9.213", align 1
  store ptr %405, ptr %"control value 9.220", align 1
  %406 = load ptr, ptr %"control value 9.220", align 1
  %407 = getelementptr i8, ptr %406, i32 4
  store ptr %407, ptr %"control value 9.221", align 1
  %408 = load ptr, ptr %"control value 9.214", align 1
  store ptr %408, ptr %"control value 9.222", align 1
  %409 = load ptr, ptr %"control value 9.222", align 1
  %410 = getelementptr i8, ptr %409, i32 4
  store ptr %410, ptr %"control value 9.223", align 1
  %411 = load ptr, ptr %"control value 9.223", align 1
  %412 = load i32, ptr %411, align 1
  store i32 %412, ptr %"control value 9.224", align 1
  %413 = load ptr, ptr %"control value 9.221", align 1
  %414 = load i32, ptr %"control value 9.224", align 1
  store i32 %414, ptr %413, align 1
  %415 = load ptr, ptr %"control value 9.213", align 1
  store ptr %415, ptr %"control value 9.225", align 1
  %416 = load ptr, ptr %"control value 9.225", align 1
  %417 = getelementptr i8, ptr %416, i32 8
  store ptr %417, ptr %"control value 9.226", align 1
  %418 = load ptr, ptr %"control value 9.214", align 1
  store ptr %418, ptr %"control value 9.227", align 1
  %419 = load ptr, ptr %"control value 9.227", align 1
  %420 = getelementptr i8, ptr %419, i32 8
  store ptr %420, ptr %"control value 9.228", align 1
  %421 = load ptr, ptr %"control value 9.228", align 1
  %422 = load i64, ptr %421, align 1
  store i64 %422, ptr %"control value 9.229", align 1
  %423 = load ptr, ptr %"control value 9.226", align 1
  %424 = load i64, ptr %"control value 9.229", align 1
  store i64 %424, ptr %423, align 1
  %425 = load ptr, ptr %"control value 9.213", align 1
  store ptr %425, ptr %"control value 9.230", align 1
  %426 = load ptr, ptr %"control value 9.230", align 1
  %427 = getelementptr i8, ptr %426, i32 16
  store ptr %427, ptr %"control value 9.231", align 1
  %428 = load ptr, ptr %"control value 9.214", align 1
  store ptr %428, ptr %"control value 9.232", align 1
  %429 = load ptr, ptr %"control value 9.232", align 1
  %430 = getelementptr i8, ptr %429, i32 16
  store ptr %430, ptr %"control value 9.233", align 1
  %431 = load ptr, ptr %"control value 9.233", align 1
  %432 = load i64, ptr %431, align 1
  store i64 %432, ptr %"control value 9.234", align 1
  %433 = load ptr, ptr %"control value 9.231", align 1
  %434 = load i64, ptr %"control value 9.234", align 1
  store i64 %434, ptr %433, align 1
  store ptr %"control value 9.212", ptr %"control value 9.235", align 1
  %435 = load i64, ptr %"control value 9.210", align 1
  %436 = load i8, ptr %"control value 9.211", align 1
  %437 = load ptr, ptr %"control value 9.235", align 1
  %438 = call i64 @tower.fn.float_signed(i64 %435, i8 zeroext %436, ptr %437)
  store i64 %438, ptr %"control value 9.236", align 1
  %439 = load i64, ptr %"control value 9.236", align 1
  ret i64 %439

if.body13:                                        ; preds = %if.end6
  %440 = getelementptr i8, ptr %layout, i32 16
  %441 = load i64, ptr %440, align 1
  store i64 %441, ptr %"control value 9.239", align 1
  %442 = getelementptr i8, ptr %right, i32 0
  %443 = load i8, ptr %442, align 1
  store i8 %443, ptr %"control value 9.240", align 1
  store ptr %"control value 9.241", ptr %"control value 9.242", align 1
  store ptr %layout, ptr %"control value 9.243", align 1
  %444 = load ptr, ptr %"control value 9.242", align 1
  store ptr %444, ptr %"control value 9.244", align 1
  %445 = load ptr, ptr %"control value 9.244", align 1
  %446 = getelementptr i8, ptr %445, i32 0
  store ptr %446, ptr %"control value 9.245", align 1
  %447 = load ptr, ptr %"control value 9.243", align 1
  store ptr %447, ptr %"control value 9.246", align 1
  %448 = load ptr, ptr %"control value 9.246", align 1
  %449 = getelementptr i8, ptr %448, i32 0
  store ptr %449, ptr %"control value 9.247", align 1
  %450 = load ptr, ptr %"control value 9.247", align 1
  %451 = load i32, ptr %450, align 1
  store i32 %451, ptr %"control value 9.248", align 1
  %452 = load ptr, ptr %"control value 9.245", align 1
  %453 = load i32, ptr %"control value 9.248", align 1
  store i32 %453, ptr %452, align 1
  %454 = load ptr, ptr %"control value 9.242", align 1
  store ptr %454, ptr %"control value 9.249", align 1
  %455 = load ptr, ptr %"control value 9.249", align 1
  %456 = getelementptr i8, ptr %455, i32 4
  store ptr %456, ptr %"control value 9.250", align 1
  %457 = load ptr, ptr %"control value 9.243", align 1
  store ptr %457, ptr %"control value 9.251", align 1
  %458 = load ptr, ptr %"control value 9.251", align 1
  %459 = getelementptr i8, ptr %458, i32 4
  store ptr %459, ptr %"control value 9.252", align 1
  %460 = load ptr, ptr %"control value 9.252", align 1
  %461 = load i32, ptr %460, align 1
  store i32 %461, ptr %"control value 9.253", align 1
  %462 = load ptr, ptr %"control value 9.250", align 1
  %463 = load i32, ptr %"control value 9.253", align 1
  store i32 %463, ptr %462, align 1
  %464 = load ptr, ptr %"control value 9.242", align 1
  store ptr %464, ptr %"control value 9.254", align 1
  %465 = load ptr, ptr %"control value 9.254", align 1
  %466 = getelementptr i8, ptr %465, i32 8
  store ptr %466, ptr %"control value 9.255", align 1
  %467 = load ptr, ptr %"control value 9.243", align 1
  store ptr %467, ptr %"control value 9.256", align 1
  %468 = load ptr, ptr %"control value 9.256", align 1
  %469 = getelementptr i8, ptr %468, i32 8
  store ptr %469, ptr %"control value 9.257", align 1
  %470 = load ptr, ptr %"control value 9.257", align 1
  %471 = load i64, ptr %470, align 1
  store i64 %471, ptr %"control value 9.258", align 1
  %472 = load ptr, ptr %"control value 9.255", align 1
  %473 = load i64, ptr %"control value 9.258", align 1
  store i64 %473, ptr %472, align 1
  %474 = load ptr, ptr %"control value 9.242", align 1
  store ptr %474, ptr %"control value 9.259", align 1
  %475 = load ptr, ptr %"control value 9.259", align 1
  %476 = getelementptr i8, ptr %475, i32 16
  store ptr %476, ptr %"control value 9.260", align 1
  %477 = load ptr, ptr %"control value 9.243", align 1
  store ptr %477, ptr %"control value 9.261", align 1
  %478 = load ptr, ptr %"control value 9.261", align 1
  %479 = getelementptr i8, ptr %478, i32 16
  store ptr %479, ptr %"control value 9.262", align 1
  %480 = load ptr, ptr %"control value 9.262", align 1
  %481 = load i64, ptr %480, align 1
  store i64 %481, ptr %"control value 9.263", align 1
  %482 = load ptr, ptr %"control value 9.260", align 1
  %483 = load i64, ptr %"control value 9.263", align 1
  store i64 %483, ptr %482, align 1
  store ptr %"control value 9.241", ptr %"control value 9.264", align 1
  %484 = load i64, ptr %"control value 9.239", align 1
  %485 = load i8, ptr %"control value 9.240", align 1
  %486 = load ptr, ptr %"control value 9.264", align 1
  %487 = call i64 @tower.fn.float_signed(i64 %484, i8 zeroext %485, ptr %486)
  store i64 %487, ptr %"control value 9.265", align 1
  %488 = load i64, ptr %"control value 9.265", align 1
  ret i64 %488

if.else14:                                        ; preds = %if.end6
  br label %if.end15

if.end15:                                         ; preds = %if.else14
  %489 = getelementptr i8, ptr %left, i32 4
  %490 = load i32, ptr %489, align 1
  store i32 %490, ptr %"control value 9.266", align 1
  %491 = load i32, ptr %"control value 9.266", align 1
  %492 = icmp eq i32 %491, 0
  %493 = zext i1 %492 to i8
  store i8 %493, ptr %"control value 9.267", align 1
  %494 = load i8, ptr %"control value 9.267", align 1
  store i8 %494, ptr %"control value 9.268", align 1
  %495 = load i8, ptr %"control value 9.267", align 1
  %496 = icmp ne i8 %495, 0
  br i1 %496, label %if.body16, label %if.else17

if.body16:                                        ; preds = %if.end15
  %497 = getelementptr i8, ptr %right, i32 4
  %498 = load i32, ptr %497, align 1
  store i32 %498, ptr %"control value 9.269", align 1
  %499 = load i32, ptr %"control value 9.269", align 1
  %500 = icmp eq i32 %499, 0
  %501 = zext i1 %500 to i8
  store i8 %501, ptr %"control value 9.270", align 1
  %502 = load i8, ptr %"control value 9.270", align 1
  store i8 %502, ptr %"control value 9.268", align 1
  br label %if.end18

if.else17:                                        ; preds = %if.end15
  br label %if.end18

if.end18:                                         ; preds = %if.else17, %if.body16
  %503 = load i8, ptr %"control value 9.268", align 1
  %504 = icmp ne i8 %503, 0
  br i1 %504, label %if.body19, label %if.else20

if.body19:                                        ; preds = %if.end18
  %505 = getelementptr i8, ptr %left, i32 0
  %506 = load i8, ptr %505, align 1
  store i8 %506, ptr %"control value 9.271", align 1
  %507 = load i8, ptr %"control value 9.271", align 1
  store i8 %507, ptr %"control value 9.272", align 1
  %508 = load i8, ptr %"control value 9.271", align 1
  %509 = icmp ne i8 %508, 0
  br i1 %509, label %if.body22, label %if.else23

if.else20:                                        ; preds = %if.end18
  br label %if.end21

if.end21:                                         ; preds = %if.else20
  %510 = getelementptr i8, ptr %left, i32 4
  %511 = load i32, ptr %510, align 1
  store i32 %511, ptr %"control value 9.299", align 1
  %512 = load i32, ptr %"control value 9.299", align 1
  %513 = icmp eq i32 %512, 0
  %514 = zext i1 %513 to i8
  store i8 %514, ptr %"control value 9.300", align 1
  %515 = load i8, ptr %"control value 9.300", align 1
  %516 = icmp ne i8 %515, 0
  br i1 %516, label %if.body25, label %if.else26

if.body22:                                        ; preds = %if.body19
  %517 = getelementptr i8, ptr %right, i32 0
  %518 = load i8, ptr %517, align 1
  store i8 %518, ptr %"control value 9.273", align 1
  %519 = load i8, ptr %"control value 9.273", align 1
  store i8 %519, ptr %"control value 9.272", align 1
  br label %if.end24

if.else23:                                        ; preds = %if.body19
  br label %if.end24

if.end24:                                         ; preds = %if.else23, %if.body22
  store ptr %"control value 9.274", ptr %"control value 9.275", align 1
  store ptr %layout, ptr %"control value 9.276", align 1
  %520 = load ptr, ptr %"control value 9.275", align 1
  store ptr %520, ptr %"control value 9.277", align 1
  %521 = load ptr, ptr %"control value 9.277", align 1
  %522 = getelementptr i8, ptr %521, i32 0
  store ptr %522, ptr %"control value 9.278", align 1
  %523 = load ptr, ptr %"control value 9.276", align 1
  store ptr %523, ptr %"control value 9.279", align 1
  %524 = load ptr, ptr %"control value 9.279", align 1
  %525 = getelementptr i8, ptr %524, i32 0
  store ptr %525, ptr %"control value 9.280", align 1
  %526 = load ptr, ptr %"control value 9.280", align 1
  %527 = load i32, ptr %526, align 1
  store i32 %527, ptr %"control value 9.281", align 1
  %528 = load ptr, ptr %"control value 9.278", align 1
  %529 = load i32, ptr %"control value 9.281", align 1
  store i32 %529, ptr %528, align 1
  %530 = load ptr, ptr %"control value 9.275", align 1
  store ptr %530, ptr %"control value 9.282", align 1
  %531 = load ptr, ptr %"control value 9.282", align 1
  %532 = getelementptr i8, ptr %531, i32 4
  store ptr %532, ptr %"control value 9.283", align 1
  %533 = load ptr, ptr %"control value 9.276", align 1
  store ptr %533, ptr %"control value 9.284", align 1
  %534 = load ptr, ptr %"control value 9.284", align 1
  %535 = getelementptr i8, ptr %534, i32 4
  store ptr %535, ptr %"control value 9.285", align 1
  %536 = load ptr, ptr %"control value 9.285", align 1
  %537 = load i32, ptr %536, align 1
  store i32 %537, ptr %"control value 9.286", align 1
  %538 = load ptr, ptr %"control value 9.283", align 1
  %539 = load i32, ptr %"control value 9.286", align 1
  store i32 %539, ptr %538, align 1
  %540 = load ptr, ptr %"control value 9.275", align 1
  store ptr %540, ptr %"control value 9.287", align 1
  %541 = load ptr, ptr %"control value 9.287", align 1
  %542 = getelementptr i8, ptr %541, i32 8
  store ptr %542, ptr %"control value 9.288", align 1
  %543 = load ptr, ptr %"control value 9.276", align 1
  store ptr %543, ptr %"control value 9.289", align 1
  %544 = load ptr, ptr %"control value 9.289", align 1
  %545 = getelementptr i8, ptr %544, i32 8
  store ptr %545, ptr %"control value 9.290", align 1
  %546 = load ptr, ptr %"control value 9.290", align 1
  %547 = load i64, ptr %546, align 1
  store i64 %547, ptr %"control value 9.291", align 1
  %548 = load ptr, ptr %"control value 9.288", align 1
  %549 = load i64, ptr %"control value 9.291", align 1
  store i64 %549, ptr %548, align 1
  %550 = load ptr, ptr %"control value 9.275", align 1
  store ptr %550, ptr %"control value 9.292", align 1
  %551 = load ptr, ptr %"control value 9.292", align 1
  %552 = getelementptr i8, ptr %551, i32 16
  store ptr %552, ptr %"control value 9.293", align 1
  %553 = load ptr, ptr %"control value 9.276", align 1
  store ptr %553, ptr %"control value 9.294", align 1
  %554 = load ptr, ptr %"control value 9.294", align 1
  %555 = getelementptr i8, ptr %554, i32 16
  store ptr %555, ptr %"control value 9.295", align 1
  %556 = load ptr, ptr %"control value 9.295", align 1
  %557 = load i64, ptr %556, align 1
  store i64 %557, ptr %"control value 9.296", align 1
  %558 = load ptr, ptr %"control value 9.293", align 1
  %559 = load i64, ptr %"control value 9.296", align 1
  store i64 %559, ptr %558, align 1
  store ptr %"control value 9.274", ptr %"control value 9.297", align 1
  %560 = load i8, ptr %"control value 9.272", align 1
  %561 = load ptr, ptr %"control value 9.297", align 1
  %562 = call i64 @tower.fn.float_signed(i64 0, i8 zeroext %560, ptr %561)
  store i64 %562, ptr %"control value 9.298", align 1
  %563 = load i64, ptr %"control value 9.298", align 1
  ret i64 %563

if.body25:                                        ; preds = %if.end21
  %564 = load i64, ptr %b, align 1
  store i64 %564, ptr %"control value 9.301", align 1
  %565 = getelementptr i8, ptr %layout, i32 8
  %566 = load i64, ptr %565, align 1
  store i64 %566, ptr %"control value 9.302", align 1
  %567 = load i64, ptr %"control value 9.302", align 1
  %568 = sub i64 %567, 1
  store i64 %568, ptr %"control value 9.303", align 1
  %569 = getelementptr i8, ptr %layout, i32 8
  %570 = load i64, ptr %569, align 1
  store i64 %570, ptr %"control value 9.304", align 1
  %571 = load i64, ptr %"control value 9.303", align 1
  %572 = load i64, ptr %"control value 9.304", align 1
  %573 = or i64 %571, %572
  store i64 %573, ptr %"control value 9.305", align 1
  %574 = load i64, ptr %"control value 9.301", align 1
  %575 = load i64, ptr %"control value 9.305", align 1
  %576 = and i64 %574, %575
  store i64 %576, ptr %"control value 9.306", align 1
  %577 = load i64, ptr %"control value 9.306", align 1
  ret i64 %577

if.else26:                                        ; preds = %if.end21
  br label %if.end27

if.end27:                                         ; preds = %if.else26
  %578 = getelementptr i8, ptr %right, i32 4
  %579 = load i32, ptr %578, align 1
  store i32 %579, ptr %"control value 9.307", align 1
  %580 = load i32, ptr %"control value 9.307", align 1
  %581 = icmp eq i32 %580, 0
  %582 = zext i1 %581 to i8
  store i8 %582, ptr %"control value 9.308", align 1
  %583 = load i8, ptr %"control value 9.308", align 1
  %584 = icmp ne i8 %583, 0
  br i1 %584, label %if.body28, label %if.else29

if.body28:                                        ; preds = %if.end27
  %585 = load i64, ptr %a, align 1
  store i64 %585, ptr %"control value 9.309", align 1
  %586 = getelementptr i8, ptr %layout, i32 8
  %587 = load i64, ptr %586, align 1
  store i64 %587, ptr %"control value 9.310", align 1
  %588 = load i64, ptr %"control value 9.310", align 1
  %589 = sub i64 %588, 1
  store i64 %589, ptr %"control value 9.311", align 1
  %590 = getelementptr i8, ptr %layout, i32 8
  %591 = load i64, ptr %590, align 1
  store i64 %591, ptr %"control value 9.312", align 1
  %592 = load i64, ptr %"control value 9.311", align 1
  %593 = load i64, ptr %"control value 9.312", align 1
  %594 = or i64 %592, %593
  store i64 %594, ptr %"control value 9.313", align 1
  %595 = load i64, ptr %"control value 9.309", align 1
  %596 = load i64, ptr %"control value 9.313", align 1
  %597 = and i64 %595, %596
  store i64 %597, ptr %"control value 9.314", align 1
  %598 = load i64, ptr %"control value 9.314", align 1
  ret i64 %598

if.else29:                                        ; preds = %if.end27
  br label %if.end30

if.end30:                                         ; preds = %if.else29
  %599 = getelementptr i8, ptr %left, i32 16
  %600 = load i32, ptr %599, align 1
  store i32 %600, ptr %"control value 9.315", align 1
  %601 = getelementptr i8, ptr %right, i32 16
  %602 = load i32, ptr %601, align 1
  store i32 %602, ptr %"control value 9.316", align 1
  %603 = load i32, ptr %"control value 9.315", align 1
  %604 = load i32, ptr %"control value 9.316", align 1
  %605 = icmp slt i32 %603, %604
  %606 = zext i1 %605 to i8
  store i8 %606, ptr %"control value 9.317", align 1
  %607 = load i8, ptr %"control value 9.317", align 1
  store i8 %607, ptr %"control value 9.318", align 1
  %608 = load i8, ptr %"control value 9.317", align 1
  %609 = icmp ne i8 %608, 0
  br i1 %609, label %if.body31, label %if.else32

if.body31:                                        ; preds = %if.end30
  br label %if.end33

if.else32:                                        ; preds = %if.end30
  %610 = getelementptr i8, ptr %left, i32 16
  %611 = load i32, ptr %610, align 1
  store i32 %611, ptr %"control value 9.319", align 1
  %612 = getelementptr i8, ptr %right, i32 16
  %613 = load i32, ptr %612, align 1
  store i32 %613, ptr %"control value 9.320", align 1
  %614 = load i32, ptr %"control value 9.319", align 1
  %615 = load i32, ptr %"control value 9.320", align 1
  %616 = icmp eq i32 %614, %615
  %617 = zext i1 %616 to i8
  store i8 %617, ptr %"control value 9.321", align 1
  %618 = load i8, ptr %"control value 9.321", align 1
  store i8 %618, ptr %"control value 9.322", align 1
  %619 = load i8, ptr %"control value 9.321", align 1
  %620 = icmp ne i8 %619, 0
  br i1 %620, label %if.body34, label %if.else35

if.end33:                                         ; preds = %if.end36, %if.body31
  %621 = load i8, ptr %"control value 9.318", align 1
  %622 = icmp ne i8 %621, 0
  br i1 %622, label %if.body37, label %if.else38

if.body34:                                        ; preds = %if.else32
  %623 = getelementptr i8, ptr %left, i32 8
  %624 = load i64, ptr %623, align 1
  store i64 %624, ptr %"control value 9.323", align 1
  %625 = getelementptr i8, ptr %right, i32 8
  %626 = load i64, ptr %625, align 1
  store i64 %626, ptr %"control value 9.324", align 1
  %627 = load i64, ptr %"control value 9.323", align 1
  %628 = load i64, ptr %"control value 9.324", align 1
  %629 = icmp ult i64 %627, %628
  %630 = zext i1 %629 to i8
  store i8 %630, ptr %"control value 9.325", align 1
  %631 = load i8, ptr %"control value 9.325", align 1
  store i8 %631, ptr %"control value 9.322", align 1
  br label %if.end36

if.else35:                                        ; preds = %if.else32
  br label %if.end36

if.end36:                                         ; preds = %if.else35, %if.body34
  %632 = load i8, ptr %"control value 9.322", align 1
  store i8 %632, ptr %"control value 9.318", align 1
  br label %if.end33

if.body37:                                        ; preds = %if.end33
  store ptr %swap, ptr %"control value 9.326", align 1
  store ptr %"control value 9.327", ptr %"control value 9.328", align 1
  store ptr %left, ptr %"control value 9.329", align 1
  %633 = load ptr, ptr %"control value 9.328", align 1
  store ptr %633, ptr %"control value 9.330", align 1
  %634 = load ptr, ptr %"control value 9.330", align 1
  %635 = getelementptr i8, ptr %634, i32 0
  store ptr %635, ptr %"control value 9.331", align 1
  %636 = load ptr, ptr %"control value 9.329", align 1
  store ptr %636, ptr %"control value 9.332", align 1
  %637 = load ptr, ptr %"control value 9.332", align 1
  %638 = getelementptr i8, ptr %637, i32 0
  store ptr %638, ptr %"control value 9.333", align 1
  %639 = load ptr, ptr %"control value 9.333", align 1
  %640 = load i8, ptr %639, align 1
  store i8 %640, ptr %"control value 9.334", align 1
  %641 = load ptr, ptr %"control value 9.331", align 1
  %642 = load i8, ptr %"control value 9.334", align 1
  store i8 %642, ptr %641, align 1
  %643 = load ptr, ptr %"control value 9.328", align 1
  store ptr %643, ptr %"control value 9.335", align 1
  %644 = load ptr, ptr %"control value 9.335", align 1
  %645 = getelementptr i8, ptr %644, i32 4
  store ptr %645, ptr %"control value 9.336", align 1
  %646 = load ptr, ptr %"control value 9.329", align 1
  store ptr %646, ptr %"control value 9.337", align 1
  %647 = load ptr, ptr %"control value 9.337", align 1
  %648 = getelementptr i8, ptr %647, i32 4
  store ptr %648, ptr %"control value 9.338", align 1
  %649 = load ptr, ptr %"control value 9.338", align 1
  %650 = load i32, ptr %649, align 1
  store i32 %650, ptr %"control value 9.339", align 1
  %651 = load ptr, ptr %"control value 9.336", align 1
  %652 = load i32, ptr %"control value 9.339", align 1
  store i32 %652, ptr %651, align 1
  %653 = load ptr, ptr %"control value 9.328", align 1
  store ptr %653, ptr %"control value 9.340", align 1
  %654 = load ptr, ptr %"control value 9.340", align 1
  %655 = getelementptr i8, ptr %654, i32 8
  store ptr %655, ptr %"control value 9.341", align 1
  %656 = load ptr, ptr %"control value 9.329", align 1
  store ptr %656, ptr %"control value 9.342", align 1
  %657 = load ptr, ptr %"control value 9.342", align 1
  %658 = getelementptr i8, ptr %657, i32 8
  store ptr %658, ptr %"control value 9.343", align 1
  %659 = load ptr, ptr %"control value 9.343", align 1
  %660 = load i64, ptr %659, align 1
  store i64 %660, ptr %"control value 9.344", align 1
  %661 = load ptr, ptr %"control value 9.341", align 1
  %662 = load i64, ptr %"control value 9.344", align 1
  store i64 %662, ptr %661, align 1
  %663 = load ptr, ptr %"control value 9.328", align 1
  store ptr %663, ptr %"control value 9.345", align 1
  %664 = load ptr, ptr %"control value 9.345", align 1
  %665 = getelementptr i8, ptr %664, i32 16
  store ptr %665, ptr %"control value 9.346", align 1
  %666 = load ptr, ptr %"control value 9.329", align 1
  store ptr %666, ptr %"control value 9.347", align 1
  %667 = load ptr, ptr %"control value 9.347", align 1
  %668 = getelementptr i8, ptr %667, i32 16
  store ptr %668, ptr %"control value 9.348", align 1
  %669 = load ptr, ptr %"control value 9.348", align 1
  %670 = load i32, ptr %669, align 1
  store i32 %670, ptr %"control value 9.349", align 1
  %671 = load ptr, ptr %"control value 9.346", align 1
  %672 = load i32, ptr %"control value 9.349", align 1
  store i32 %672, ptr %671, align 1
  %673 = load ptr, ptr %"control value 9.326", align 1
  store ptr %673, ptr %"control value 9.350", align 1
  store ptr %"control value 9.327", ptr %"control value 9.351", align 1
  %674 = load ptr, ptr %"control value 9.350", align 1
  store ptr %674, ptr %"control value 9.352", align 1
  %675 = load ptr, ptr %"control value 9.352", align 1
  %676 = getelementptr i8, ptr %675, i32 0
  store ptr %676, ptr %"control value 9.353", align 1
  %677 = load ptr, ptr %"control value 9.351", align 1
  store ptr %677, ptr %"control value 9.354", align 1
  %678 = load ptr, ptr %"control value 9.354", align 1
  %679 = getelementptr i8, ptr %678, i32 0
  store ptr %679, ptr %"control value 9.355", align 1
  %680 = load ptr, ptr %"control value 9.355", align 1
  %681 = load i8, ptr %680, align 1
  store i8 %681, ptr %"control value 9.356", align 1
  %682 = load ptr, ptr %"control value 9.353", align 1
  %683 = load i8, ptr %"control value 9.356", align 1
  store i8 %683, ptr %682, align 1
  %684 = load ptr, ptr %"control value 9.350", align 1
  store ptr %684, ptr %"control value 9.357", align 1
  %685 = load ptr, ptr %"control value 9.357", align 1
  %686 = getelementptr i8, ptr %685, i32 4
  store ptr %686, ptr %"control value 9.358", align 1
  %687 = load ptr, ptr %"control value 9.351", align 1
  store ptr %687, ptr %"control value 9.359", align 1
  %688 = load ptr, ptr %"control value 9.359", align 1
  %689 = getelementptr i8, ptr %688, i32 4
  store ptr %689, ptr %"control value 9.360", align 1
  %690 = load ptr, ptr %"control value 9.360", align 1
  %691 = load i32, ptr %690, align 1
  store i32 %691, ptr %"control value 9.361", align 1
  %692 = load ptr, ptr %"control value 9.358", align 1
  %693 = load i32, ptr %"control value 9.361", align 1
  store i32 %693, ptr %692, align 1
  %694 = load ptr, ptr %"control value 9.350", align 1
  store ptr %694, ptr %"control value 9.362", align 1
  %695 = load ptr, ptr %"control value 9.362", align 1
  %696 = getelementptr i8, ptr %695, i32 8
  store ptr %696, ptr %"control value 9.363", align 1
  %697 = load ptr, ptr %"control value 9.351", align 1
  store ptr %697, ptr %"control value 9.364", align 1
  %698 = load ptr, ptr %"control value 9.364", align 1
  %699 = getelementptr i8, ptr %698, i32 8
  store ptr %699, ptr %"control value 9.365", align 1
  %700 = load ptr, ptr %"control value 9.365", align 1
  %701 = load i64, ptr %700, align 1
  store i64 %701, ptr %"control value 9.366", align 1
  %702 = load ptr, ptr %"control value 9.363", align 1
  %703 = load i64, ptr %"control value 9.366", align 1
  store i64 %703, ptr %702, align 1
  %704 = load ptr, ptr %"control value 9.350", align 1
  store ptr %704, ptr %"control value 9.367", align 1
  %705 = load ptr, ptr %"control value 9.367", align 1
  %706 = getelementptr i8, ptr %705, i32 16
  store ptr %706, ptr %"control value 9.368", align 1
  %707 = load ptr, ptr %"control value 9.351", align 1
  store ptr %707, ptr %"control value 9.369", align 1
  %708 = load ptr, ptr %"control value 9.369", align 1
  %709 = getelementptr i8, ptr %708, i32 16
  store ptr %709, ptr %"control value 9.370", align 1
  %710 = load ptr, ptr %"control value 9.370", align 1
  %711 = load i32, ptr %710, align 1
  store i32 %711, ptr %"control value 9.371", align 1
  %712 = load ptr, ptr %"control value 9.368", align 1
  %713 = load i32, ptr %"control value 9.371", align 1
  store i32 %713, ptr %712, align 1
  store ptr %left, ptr %"control value 9.372", align 1
  store ptr %"control value 9.373", ptr %"control value 9.374", align 1
  store ptr %right, ptr %"control value 9.375", align 1
  %714 = load ptr, ptr %"control value 9.374", align 1
  store ptr %714, ptr %"control value 9.376", align 1
  %715 = load ptr, ptr %"control value 9.376", align 1
  %716 = getelementptr i8, ptr %715, i32 0
  store ptr %716, ptr %"control value 9.377", align 1
  %717 = load ptr, ptr %"control value 9.375", align 1
  store ptr %717, ptr %"control value 9.378", align 1
  %718 = load ptr, ptr %"control value 9.378", align 1
  %719 = getelementptr i8, ptr %718, i32 0
  store ptr %719, ptr %"control value 9.379", align 1
  %720 = load ptr, ptr %"control value 9.379", align 1
  %721 = load i8, ptr %720, align 1
  store i8 %721, ptr %"control value 9.380", align 1
  %722 = load ptr, ptr %"control value 9.377", align 1
  %723 = load i8, ptr %"control value 9.380", align 1
  store i8 %723, ptr %722, align 1
  %724 = load ptr, ptr %"control value 9.374", align 1
  store ptr %724, ptr %"control value 9.381", align 1
  %725 = load ptr, ptr %"control value 9.381", align 1
  %726 = getelementptr i8, ptr %725, i32 4
  store ptr %726, ptr %"control value 9.382", align 1
  %727 = load ptr, ptr %"control value 9.375", align 1
  store ptr %727, ptr %"control value 9.383", align 1
  %728 = load ptr, ptr %"control value 9.383", align 1
  %729 = getelementptr i8, ptr %728, i32 4
  store ptr %729, ptr %"control value 9.384", align 1
  %730 = load ptr, ptr %"control value 9.384", align 1
  %731 = load i32, ptr %730, align 1
  store i32 %731, ptr %"control value 9.385", align 1
  %732 = load ptr, ptr %"control value 9.382", align 1
  %733 = load i32, ptr %"control value 9.385", align 1
  store i32 %733, ptr %732, align 1
  %734 = load ptr, ptr %"control value 9.374", align 1
  store ptr %734, ptr %"control value 9.386", align 1
  %735 = load ptr, ptr %"control value 9.386", align 1
  %736 = getelementptr i8, ptr %735, i32 8
  store ptr %736, ptr %"control value 9.387", align 1
  %737 = load ptr, ptr %"control value 9.375", align 1
  store ptr %737, ptr %"control value 9.388", align 1
  %738 = load ptr, ptr %"control value 9.388", align 1
  %739 = getelementptr i8, ptr %738, i32 8
  store ptr %739, ptr %"control value 9.389", align 1
  %740 = load ptr, ptr %"control value 9.389", align 1
  %741 = load i64, ptr %740, align 1
  store i64 %741, ptr %"control value 9.390", align 1
  %742 = load ptr, ptr %"control value 9.387", align 1
  %743 = load i64, ptr %"control value 9.390", align 1
  store i64 %743, ptr %742, align 1
  %744 = load ptr, ptr %"control value 9.374", align 1
  store ptr %744, ptr %"control value 9.391", align 1
  %745 = load ptr, ptr %"control value 9.391", align 1
  %746 = getelementptr i8, ptr %745, i32 16
  store ptr %746, ptr %"control value 9.392", align 1
  %747 = load ptr, ptr %"control value 9.375", align 1
  store ptr %747, ptr %"control value 9.393", align 1
  %748 = load ptr, ptr %"control value 9.393", align 1
  %749 = getelementptr i8, ptr %748, i32 16
  store ptr %749, ptr %"control value 9.394", align 1
  %750 = load ptr, ptr %"control value 9.394", align 1
  %751 = load i32, ptr %750, align 1
  store i32 %751, ptr %"control value 9.395", align 1
  %752 = load ptr, ptr %"control value 9.392", align 1
  %753 = load i32, ptr %"control value 9.395", align 1
  store i32 %753, ptr %752, align 1
  %754 = load ptr, ptr %"control value 9.372", align 1
  store ptr %754, ptr %"control value 9.396", align 1
  store ptr %"control value 9.373", ptr %"control value 9.397", align 1
  %755 = load ptr, ptr %"control value 9.396", align 1
  store ptr %755, ptr %"control value 9.398", align 1
  %756 = load ptr, ptr %"control value 9.398", align 1
  %757 = getelementptr i8, ptr %756, i32 0
  store ptr %757, ptr %"control value 9.399", align 1
  %758 = load ptr, ptr %"control value 9.397", align 1
  store ptr %758, ptr %"control value 9.400", align 1
  %759 = load ptr, ptr %"control value 9.400", align 1
  %760 = getelementptr i8, ptr %759, i32 0
  store ptr %760, ptr %"control value 9.401", align 1
  %761 = load ptr, ptr %"control value 9.401", align 1
  %762 = load i8, ptr %761, align 1
  store i8 %762, ptr %"control value 9.402", align 1
  %763 = load ptr, ptr %"control value 9.399", align 1
  %764 = load i8, ptr %"control value 9.402", align 1
  store i8 %764, ptr %763, align 1
  %765 = load ptr, ptr %"control value 9.396", align 1
  store ptr %765, ptr %"control value 9.403", align 1
  %766 = load ptr, ptr %"control value 9.403", align 1
  %767 = getelementptr i8, ptr %766, i32 4
  store ptr %767, ptr %"control value 9.404", align 1
  %768 = load ptr, ptr %"control value 9.397", align 1
  store ptr %768, ptr %"control value 9.405", align 1
  %769 = load ptr, ptr %"control value 9.405", align 1
  %770 = getelementptr i8, ptr %769, i32 4
  store ptr %770, ptr %"control value 9.406", align 1
  %771 = load ptr, ptr %"control value 9.406", align 1
  %772 = load i32, ptr %771, align 1
  store i32 %772, ptr %"control value 9.407", align 1
  %773 = load ptr, ptr %"control value 9.404", align 1
  %774 = load i32, ptr %"control value 9.407", align 1
  store i32 %774, ptr %773, align 1
  %775 = load ptr, ptr %"control value 9.396", align 1
  store ptr %775, ptr %"control value 9.408", align 1
  %776 = load ptr, ptr %"control value 9.408", align 1
  %777 = getelementptr i8, ptr %776, i32 8
  store ptr %777, ptr %"control value 9.409", align 1
  %778 = load ptr, ptr %"control value 9.397", align 1
  store ptr %778, ptr %"control value 9.410", align 1
  %779 = load ptr, ptr %"control value 9.410", align 1
  %780 = getelementptr i8, ptr %779, i32 8
  store ptr %780, ptr %"control value 9.411", align 1
  %781 = load ptr, ptr %"control value 9.411", align 1
  %782 = load i64, ptr %781, align 1
  store i64 %782, ptr %"control value 9.412", align 1
  %783 = load ptr, ptr %"control value 9.409", align 1
  %784 = load i64, ptr %"control value 9.412", align 1
  store i64 %784, ptr %783, align 1
  %785 = load ptr, ptr %"control value 9.396", align 1
  store ptr %785, ptr %"control value 9.413", align 1
  %786 = load ptr, ptr %"control value 9.413", align 1
  %787 = getelementptr i8, ptr %786, i32 16
  store ptr %787, ptr %"control value 9.414", align 1
  %788 = load ptr, ptr %"control value 9.397", align 1
  store ptr %788, ptr %"control value 9.415", align 1
  %789 = load ptr, ptr %"control value 9.415", align 1
  %790 = getelementptr i8, ptr %789, i32 16
  store ptr %790, ptr %"control value 9.416", align 1
  %791 = load ptr, ptr %"control value 9.416", align 1
  %792 = load i32, ptr %791, align 1
  store i32 %792, ptr %"control value 9.417", align 1
  %793 = load ptr, ptr %"control value 9.414", align 1
  %794 = load i32, ptr %"control value 9.417", align 1
  store i32 %794, ptr %793, align 1
  store ptr %right, ptr %"control value 9.418", align 1
  store ptr %"control value 9.419", ptr %"control value 9.420", align 1
  store ptr %swap, ptr %"control value 9.421", align 1
  %795 = load ptr, ptr %"control value 9.420", align 1
  store ptr %795, ptr %"control value 9.422", align 1
  %796 = load ptr, ptr %"control value 9.422", align 1
  %797 = getelementptr i8, ptr %796, i32 0
  store ptr %797, ptr %"control value 9.423", align 1
  %798 = load ptr, ptr %"control value 9.421", align 1
  store ptr %798, ptr %"control value 9.424", align 1
  %799 = load ptr, ptr %"control value 9.424", align 1
  %800 = getelementptr i8, ptr %799, i32 0
  store ptr %800, ptr %"control value 9.425", align 1
  %801 = load ptr, ptr %"control value 9.425", align 1
  %802 = load i8, ptr %801, align 1
  store i8 %802, ptr %"control value 9.426", align 1
  %803 = load ptr, ptr %"control value 9.423", align 1
  %804 = load i8, ptr %"control value 9.426", align 1
  store i8 %804, ptr %803, align 1
  %805 = load ptr, ptr %"control value 9.420", align 1
  store ptr %805, ptr %"control value 9.427", align 1
  %806 = load ptr, ptr %"control value 9.427", align 1
  %807 = getelementptr i8, ptr %806, i32 4
  store ptr %807, ptr %"control value 9.428", align 1
  %808 = load ptr, ptr %"control value 9.421", align 1
  store ptr %808, ptr %"control value 9.429", align 1
  %809 = load ptr, ptr %"control value 9.429", align 1
  %810 = getelementptr i8, ptr %809, i32 4
  store ptr %810, ptr %"control value 9.430", align 1
  %811 = load ptr, ptr %"control value 9.430", align 1
  %812 = load i32, ptr %811, align 1
  store i32 %812, ptr %"control value 9.431", align 1
  %813 = load ptr, ptr %"control value 9.428", align 1
  %814 = load i32, ptr %"control value 9.431", align 1
  store i32 %814, ptr %813, align 1
  %815 = load ptr, ptr %"control value 9.420", align 1
  store ptr %815, ptr %"control value 9.432", align 1
  %816 = load ptr, ptr %"control value 9.432", align 1
  %817 = getelementptr i8, ptr %816, i32 8
  store ptr %817, ptr %"control value 9.433", align 1
  %818 = load ptr, ptr %"control value 9.421", align 1
  store ptr %818, ptr %"control value 9.434", align 1
  %819 = load ptr, ptr %"control value 9.434", align 1
  %820 = getelementptr i8, ptr %819, i32 8
  store ptr %820, ptr %"control value 9.435", align 1
  %821 = load ptr, ptr %"control value 9.435", align 1
  %822 = load i64, ptr %821, align 1
  store i64 %822, ptr %"control value 9.436", align 1
  %823 = load ptr, ptr %"control value 9.433", align 1
  %824 = load i64, ptr %"control value 9.436", align 1
  store i64 %824, ptr %823, align 1
  %825 = load ptr, ptr %"control value 9.420", align 1
  store ptr %825, ptr %"control value 9.437", align 1
  %826 = load ptr, ptr %"control value 9.437", align 1
  %827 = getelementptr i8, ptr %826, i32 16
  store ptr %827, ptr %"control value 9.438", align 1
  %828 = load ptr, ptr %"control value 9.421", align 1
  store ptr %828, ptr %"control value 9.439", align 1
  %829 = load ptr, ptr %"control value 9.439", align 1
  %830 = getelementptr i8, ptr %829, i32 16
  store ptr %830, ptr %"control value 9.440", align 1
  %831 = load ptr, ptr %"control value 9.440", align 1
  %832 = load i32, ptr %831, align 1
  store i32 %832, ptr %"control value 9.441", align 1
  %833 = load ptr, ptr %"control value 9.438", align 1
  %834 = load i32, ptr %"control value 9.441", align 1
  store i32 %834, ptr %833, align 1
  %835 = load ptr, ptr %"control value 9.418", align 1
  store ptr %835, ptr %"control value 9.442", align 1
  store ptr %"control value 9.419", ptr %"control value 9.443", align 1
  %836 = load ptr, ptr %"control value 9.442", align 1
  store ptr %836, ptr %"control value 9.444", align 1
  %837 = load ptr, ptr %"control value 9.444", align 1
  %838 = getelementptr i8, ptr %837, i32 0
  store ptr %838, ptr %"control value 9.445", align 1
  %839 = load ptr, ptr %"control value 9.443", align 1
  store ptr %839, ptr %"control value 9.446", align 1
  %840 = load ptr, ptr %"control value 9.446", align 1
  %841 = getelementptr i8, ptr %840, i32 0
  store ptr %841, ptr %"control value 9.447", align 1
  %842 = load ptr, ptr %"control value 9.447", align 1
  %843 = load i8, ptr %842, align 1
  store i8 %843, ptr %"control value 9.448", align 1
  %844 = load ptr, ptr %"control value 9.445", align 1
  %845 = load i8, ptr %"control value 9.448", align 1
  store i8 %845, ptr %844, align 1
  %846 = load ptr, ptr %"control value 9.442", align 1
  store ptr %846, ptr %"control value 9.449", align 1
  %847 = load ptr, ptr %"control value 9.449", align 1
  %848 = getelementptr i8, ptr %847, i32 4
  store ptr %848, ptr %"control value 9.450", align 1
  %849 = load ptr, ptr %"control value 9.443", align 1
  store ptr %849, ptr %"control value 9.451", align 1
  %850 = load ptr, ptr %"control value 9.451", align 1
  %851 = getelementptr i8, ptr %850, i32 4
  store ptr %851, ptr %"control value 9.452", align 1
  %852 = load ptr, ptr %"control value 9.452", align 1
  %853 = load i32, ptr %852, align 1
  store i32 %853, ptr %"control value 9.453", align 1
  %854 = load ptr, ptr %"control value 9.450", align 1
  %855 = load i32, ptr %"control value 9.453", align 1
  store i32 %855, ptr %854, align 1
  %856 = load ptr, ptr %"control value 9.442", align 1
  store ptr %856, ptr %"control value 9.454", align 1
  %857 = load ptr, ptr %"control value 9.454", align 1
  %858 = getelementptr i8, ptr %857, i32 8
  store ptr %858, ptr %"control value 9.455", align 1
  %859 = load ptr, ptr %"control value 9.443", align 1
  store ptr %859, ptr %"control value 9.456", align 1
  %860 = load ptr, ptr %"control value 9.456", align 1
  %861 = getelementptr i8, ptr %860, i32 8
  store ptr %861, ptr %"control value 9.457", align 1
  %862 = load ptr, ptr %"control value 9.457", align 1
  %863 = load i64, ptr %862, align 1
  store i64 %863, ptr %"control value 9.458", align 1
  %864 = load ptr, ptr %"control value 9.455", align 1
  %865 = load i64, ptr %"control value 9.458", align 1
  store i64 %865, ptr %864, align 1
  %866 = load ptr, ptr %"control value 9.442", align 1
  store ptr %866, ptr %"control value 9.459", align 1
  %867 = load ptr, ptr %"control value 9.459", align 1
  %868 = getelementptr i8, ptr %867, i32 16
  store ptr %868, ptr %"control value 9.460", align 1
  %869 = load ptr, ptr %"control value 9.443", align 1
  store ptr %869, ptr %"control value 9.461", align 1
  %870 = load ptr, ptr %"control value 9.461", align 1
  %871 = getelementptr i8, ptr %870, i32 16
  store ptr %871, ptr %"control value 9.462", align 1
  %872 = load ptr, ptr %"control value 9.462", align 1
  %873 = load i32, ptr %872, align 1
  store i32 %873, ptr %"control value 9.463", align 1
  %874 = load ptr, ptr %"control value 9.460", align 1
  %875 = load i32, ptr %"control value 9.463", align 1
  store i32 %875, ptr %874, align 1
  br label %if.end39

if.else38:                                        ; preds = %if.end33
  br label %if.end39

if.end39:                                         ; preds = %if.else38, %if.body37
  %876 = getelementptr i8, ptr %left, i32 8
  %877 = load i64, ptr %876, align 1
  store i64 %877, ptr %"control value 9.464", align 1
  store i32 3, ptr %"control value 9.465", align 1
  %878 = load i32, ptr %"control value 9.465", align 1
  %879 = and i32 %878, 63
  store i32 %879, ptr %"control value 9.466", align 1
  %880 = load i32, ptr %"control value 9.466", align 1
  store i32 %880, ptr %"control value 9.467", align 1
  %881 = load i64, ptr %"control value 9.464", align 1
  store i64 %881, ptr %"control value 9.468", align 1
  br label %loop

loop:                                             ; preds = %if.end42, %if.end39
  %882 = load i32, ptr %"control value 9.467", align 1
  %883 = icmp eq i32 %882, 0
  %884 = zext i1 %883 to i8
  store i8 %884, ptr %"control value 9.469", align 1
  %885 = load i8, ptr %"control value 9.469", align 1
  %886 = icmp ne i8 %885, 0
  br i1 %886, label %if.body40, label %if.else41

loop.end:                                         ; preds = %if.body40
  %887 = load i64, ptr %"control value 9.468", align 1
  store i64 %887, ptr %x, align 1
  %888 = getelementptr i8, ptr %right, i32 8
  %889 = load i64, ptr %888, align 1
  store i64 %889, ptr %"control value 9.472", align 1
  store i32 3, ptr %"control value 9.473", align 1
  %890 = load i32, ptr %"control value 9.473", align 1
  %891 = and i32 %890, 63
  store i32 %891, ptr %"control value 9.474", align 1
  %892 = load i32, ptr %"control value 9.474", align 1
  store i32 %892, ptr %"control value 9.475", align 1
  %893 = load i64, ptr %"control value 9.472", align 1
  store i64 %893, ptr %"control value 9.476", align 1
  br label %loop43

if.body40:                                        ; preds = %loop
  br label %loop.end

if.else41:                                        ; preds = %loop
  br label %if.end42

if.end42:                                         ; preds = %if.else41
  %894 = load i64, ptr %"control value 9.468", align 1
  %895 = mul i64 %894, 2
  store i64 %895, ptr %"control value 9.470", align 1
  %896 = load i64, ptr %"control value 9.470", align 1
  store i64 %896, ptr %"control value 9.468", align 1
  %897 = load i32, ptr %"control value 9.467", align 1
  %898 = sub i32 %897, 1
  store i32 %898, ptr %"control value 9.471", align 1
  %899 = load i32, ptr %"control value 9.471", align 1
  store i32 %899, ptr %"control value 9.467", align 1
  br label %loop

loop43:                                           ; preds = %if.end47, %loop.end
  %900 = load i32, ptr %"control value 9.475", align 1
  %901 = icmp eq i32 %900, 0
  %902 = zext i1 %901 to i8
  store i8 %902, ptr %"control value 9.477", align 1
  %903 = load i8, ptr %"control value 9.477", align 1
  %904 = icmp ne i8 %903, 0
  br i1 %904, label %if.body45, label %if.else46

loop.end44:                                       ; preds = %if.body45
  %905 = getelementptr i8, ptr %left, i32 16
  %906 = load i32, ptr %905, align 1
  store i32 %906, ptr %"control value 9.480", align 1
  %907 = getelementptr i8, ptr %right, i32 16
  %908 = load i32, ptr %907, align 1
  store i32 %908, ptr %"control value 9.481", align 1
  %909 = load i32, ptr %"control value 9.480", align 1
  %910 = load i32, ptr %"control value 9.481", align 1
  %911 = sub i32 %909, %910
  store i32 %911, ptr %"control value 9.482", align 1
  %912 = load i32, ptr %"control value 9.482", align 1
  %913 = sext i32 %912 to i64
  %914 = icmp sge i64 %913, 0
  %915 = icmp ule i64 %913, 4294967295
  %916 = and i1 %914, %915
  br i1 %916, label %valid, label %error

if.body45:                                        ; preds = %loop43
  br label %loop.end44

if.else46:                                        ; preds = %loop43
  br label %if.end47

if.end47:                                         ; preds = %if.else46
  %917 = load i64, ptr %"control value 9.476", align 1
  %918 = mul i64 %917, 2
  store i64 %918, ptr %"control value 9.478", align 1
  %919 = load i64, ptr %"control value 9.478", align 1
  store i64 %919, ptr %"control value 9.476", align 1
  %920 = load i32, ptr %"control value 9.475", align 1
  %921 = sub i32 %920, 1
  store i32 %921, ptr %"control value 9.479", align 1
  %922 = load i32, ptr %"control value 9.479", align 1
  store i32 %922, ptr %"control value 9.475", align 1
  br label %loop43

valid:                                            ; preds = %loop.end44
  store i32 %912, ptr %"control value 9.483", align 1
  %923 = load i64, ptr %"control value 9.476", align 1
  %924 = load i32, ptr %"control value 9.483", align 1
  %925 = call i64 @tower.fn.float_shift_jam(i64 %923, i32 %924)
  store i64 %925, ptr %"control value 9.484", align 1
  %926 = load i64, ptr %"control value 9.484", align 1
  store i64 %926, ptr %y, align 1
  %927 = getelementptr i8, ptr %left, i32 0
  %928 = load i8, ptr %927, align 1
  store i8 %928, ptr %"control value 9.485", align 1
  %929 = getelementptr i8, ptr %right, i32 0
  %930 = load i8, ptr %929, align 1
  store i8 %930, ptr %"control value 9.486", align 1
  %931 = load i8, ptr %"control value 9.485", align 1
  %932 = load i8, ptr %"control value 9.486", align 1
  %933 = icmp eq i8 %931, %932
  %934 = zext i1 %933 to i8
  store i8 %934, ptr %"control value 9.487", align 1
  store i64 0, ptr %"control value 9.488", align 1
  %935 = load i8, ptr %"control value 9.487", align 1
  %936 = icmp ne i8 %935, 0
  br i1 %936, label %if.body48, label %if.else49

error:                                            ; preds = %loop.end44
  call void @tower_trap(ptr @14, i32 24493)
  unreachable

if.body48:                                        ; preds = %valid
  %937 = load i64, ptr %x, align 1
  store i64 %937, ptr %"control value 9.489", align 1
  %938 = load i64, ptr %y, align 1
  store i64 %938, ptr %"control value 9.490", align 1
  %939 = load i64, ptr %"control value 9.489", align 1
  %940 = load i64, ptr %"control value 9.490", align 1
  %941 = add i64 %939, %940
  store i64 %941, ptr %"control value 9.491", align 1
  %942 = load i64, ptr %"control value 9.491", align 1
  store i64 %942, ptr %"control value 9.488", align 1
  br label %if.end50

if.else49:                                        ; preds = %valid
  %943 = load i64, ptr %x, align 1
  store i64 %943, ptr %"control value 9.492", align 1
  %944 = load i64, ptr %y, align 1
  store i64 %944, ptr %"control value 9.493", align 1
  %945 = load i64, ptr %"control value 9.492", align 1
  %946 = load i64, ptr %"control value 9.493", align 1
  %947 = sub i64 %945, %946
  store i64 %947, ptr %"control value 9.494", align 1
  %948 = load i64, ptr %"control value 9.494", align 1
  store i64 %948, ptr %"control value 9.488", align 1
  br label %if.end50

if.end50:                                         ; preds = %if.else49, %if.body48
  %949 = load i64, ptr %"control value 9.488", align 1
  store i64 %949, ptr %sum, align 1
  %950 = load i64, ptr %sum, align 1
  store i64 %950, ptr %"control value 9.495", align 1
  %951 = load i64, ptr %"control value 9.495", align 1
  %952 = icmp eq i64 %951, 0
  %953 = zext i1 %952 to i8
  store i8 %953, ptr %"control value 9.496", align 1
  %954 = load i8, ptr %"control value 9.496", align 1
  %955 = icmp ne i8 %954, 0
  br i1 %955, label %if.body51, label %if.else52

if.body51:                                        ; preds = %if.end50
  ret i64 0

if.else52:                                        ; preds = %if.end50
  br label %if.end53

if.end53:                                         ; preds = %if.else52
  %956 = getelementptr i8, ptr %left, i32 0
  %957 = load i8, ptr %956, align 1
  store i8 %957, ptr %"control value 9.497", align 1
  %958 = getelementptr i8, ptr %left, i32 16
  %959 = load i32, ptr %958, align 1
  store i32 %959, ptr %"control value 9.498", align 1
  %960 = load i64, ptr %sum, align 1
  store i64 %960, ptr %"control value 9.499", align 1
  store ptr %"control value 9.500", ptr %"control value 9.501", align 1
  store ptr %layout, ptr %"control value 9.502", align 1
  %961 = load ptr, ptr %"control value 9.501", align 1
  store ptr %961, ptr %"control value 9.503", align 1
  %962 = load ptr, ptr %"control value 9.503", align 1
  %963 = getelementptr i8, ptr %962, i32 0
  store ptr %963, ptr %"control value 9.504", align 1
  %964 = load ptr, ptr %"control value 9.502", align 1
  store ptr %964, ptr %"control value 9.505", align 1
  %965 = load ptr, ptr %"control value 9.505", align 1
  %966 = getelementptr i8, ptr %965, i32 0
  store ptr %966, ptr %"control value 9.506", align 1
  %967 = load ptr, ptr %"control value 9.506", align 1
  %968 = load i32, ptr %967, align 1
  store i32 %968, ptr %"control value 9.507", align 1
  %969 = load ptr, ptr %"control value 9.504", align 1
  %970 = load i32, ptr %"control value 9.507", align 1
  store i32 %970, ptr %969, align 1
  %971 = load ptr, ptr %"control value 9.501", align 1
  store ptr %971, ptr %"control value 9.508", align 1
  %972 = load ptr, ptr %"control value 9.508", align 1
  %973 = getelementptr i8, ptr %972, i32 4
  store ptr %973, ptr %"control value 9.509", align 1
  %974 = load ptr, ptr %"control value 9.502", align 1
  store ptr %974, ptr %"control value 9.510", align 1
  %975 = load ptr, ptr %"control value 9.510", align 1
  %976 = getelementptr i8, ptr %975, i32 4
  store ptr %976, ptr %"control value 9.511", align 1
  %977 = load ptr, ptr %"control value 9.511", align 1
  %978 = load i32, ptr %977, align 1
  store i32 %978, ptr %"control value 9.512", align 1
  %979 = load ptr, ptr %"control value 9.509", align 1
  %980 = load i32, ptr %"control value 9.512", align 1
  store i32 %980, ptr %979, align 1
  %981 = load ptr, ptr %"control value 9.501", align 1
  store ptr %981, ptr %"control value 9.513", align 1
  %982 = load ptr, ptr %"control value 9.513", align 1
  %983 = getelementptr i8, ptr %982, i32 8
  store ptr %983, ptr %"control value 9.514", align 1
  %984 = load ptr, ptr %"control value 9.502", align 1
  store ptr %984, ptr %"control value 9.515", align 1
  %985 = load ptr, ptr %"control value 9.515", align 1
  %986 = getelementptr i8, ptr %985, i32 8
  store ptr %986, ptr %"control value 9.516", align 1
  %987 = load ptr, ptr %"control value 9.516", align 1
  %988 = load i64, ptr %987, align 1
  store i64 %988, ptr %"control value 9.517", align 1
  %989 = load ptr, ptr %"control value 9.514", align 1
  %990 = load i64, ptr %"control value 9.517", align 1
  store i64 %990, ptr %989, align 1
  %991 = load ptr, ptr %"control value 9.501", align 1
  store ptr %991, ptr %"control value 9.518", align 1
  %992 = load ptr, ptr %"control value 9.518", align 1
  %993 = getelementptr i8, ptr %992, i32 16
  store ptr %993, ptr %"control value 9.519", align 1
  %994 = load ptr, ptr %"control value 9.502", align 1
  store ptr %994, ptr %"control value 9.520", align 1
  %995 = load ptr, ptr %"control value 9.520", align 1
  %996 = getelementptr i8, ptr %995, i32 16
  store ptr %996, ptr %"control value 9.521", align 1
  %997 = load ptr, ptr %"control value 9.521", align 1
  %998 = load i64, ptr %997, align 1
  store i64 %998, ptr %"control value 9.522", align 1
  %999 = load ptr, ptr %"control value 9.519", align 1
  %1000 = load i64, ptr %"control value 9.522", align 1
  store i64 %1000, ptr %999, align 1
  store ptr %"control value 9.500", ptr %"control value 9.523", align 1
  %1001 = load i8, ptr %"control value 9.497", align 1
  %1002 = load i32, ptr %"control value 9.498", align 1
  %1003 = load i64, ptr %"control value 9.499", align 1
  %1004 = load ptr, ptr %"control value 9.523", align 1
  %1005 = call i64 @tower.fn.float_pack(i8 zeroext %1001, i32 %1002, i64 %1003, ptr %1004)
  store i64 %1005, ptr %"control value 9.524", align 1
  %1006 = load i64, ptr %"control value 9.524", align 1
  ret i64 %1006
}

define internal void @tower.fn.float_product(i64 %0, i64 %1, ptr %2) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %low = alloca i64, align 8
  %middle = alloca i64, align 8
  %other = alloca i64, align 8
  %high = alloca i64, align 8
  %next = alloca i64, align 8
  %"aggregate value 10.0" = alloca ptr, align 4
  %"control value 10.0" = alloca i64, align 8
  %"control value 10.1" = alloca i64, align 8
  %"control value 10.2" = alloca i64, align 8
  %"control value 10.3" = alloca i64, align 8
  %"control value 10.4" = alloca i64, align 8
  %"control value 10.5" = alloca i64, align 8
  %"control value 10.6" = alloca i64, align 8
  %"control value 10.7" = alloca i64, align 8
  %"control value 10.8" = alloca i32, align 4
  %"control value 10.9" = alloca i32, align 4
  %"control value 10.10" = alloca i32, align 4
  %"control value 10.11" = alloca i64, align 8
  %"control value 10.12" = alloca i8, align 1
  %"control value 10.13" = alloca i64, align 8
  %"control value 10.14" = alloca i32, align 4
  %"control value 10.15" = alloca i64, align 8
  %"control value 10.16" = alloca i64, align 8
  %"control value 10.17" = alloca i64, align 8
  %"control value 10.18" = alloca i64, align 8
  %"control value 10.19" = alloca i64, align 8
  %"control value 10.20" = alloca i64, align 8
  %"control value 10.21" = alloca i64, align 8
  %"control value 10.22" = alloca i64, align 8
  %"control value 10.23" = alloca i32, align 4
  %"control value 10.24" = alloca i32, align 4
  %"control value 10.25" = alloca i32, align 4
  %"control value 10.26" = alloca i64, align 8
  %"control value 10.27" = alloca i8, align 1
  %"control value 10.28" = alloca i64, align 8
  %"control value 10.29" = alloca i32, align 4
  %"control value 10.30" = alloca i64, align 8
  %"control value 10.31" = alloca i64, align 8
  %"control value 10.32" = alloca i32, align 4
  %"control value 10.33" = alloca i32, align 4
  %"control value 10.34" = alloca i32, align 4
  %"control value 10.35" = alloca i64, align 8
  %"control value 10.36" = alloca i8, align 1
  %"control value 10.37" = alloca i64, align 8
  %"control value 10.38" = alloca i32, align 4
  %"control value 10.39" = alloca i64, align 8
  %"control value 10.40" = alloca i32, align 4
  %"control value 10.41" = alloca i32, align 4
  %"control value 10.42" = alloca i32, align 4
  %"control value 10.43" = alloca i64, align 8
  %"control value 10.44" = alloca i8, align 1
  %"control value 10.45" = alloca i64, align 8
  %"control value 10.46" = alloca i32, align 4
  %"control value 10.47" = alloca i64, align 8
  %"control value 10.48" = alloca i64, align 8
  %"control value 10.49" = alloca i64, align 8
  %"control value 10.50" = alloca i32, align 4
  %"control value 10.51" = alloca i32, align 4
  %"control value 10.52" = alloca i32, align 4
  %"control value 10.53" = alloca i64, align 8
  %"control value 10.54" = alloca i8, align 1
  %"control value 10.55" = alloca i64, align 8
  %"control value 10.56" = alloca i32, align 4
  %"control value 10.57" = alloca i64, align 8
  %"control value 10.58" = alloca ptr, align 4
  %"control value 10.59" = alloca i64, align 8
  %"control value 10.60" = alloca i64, align 8
  %"control value 10.61" = alloca i32, align 4
  %"control value 10.62" = alloca i32, align 4
  %"control value 10.63" = alloca i32, align 4
  %"control value 10.64" = alloca i64, align 8
  %"control value 10.65" = alloca i8, align 1
  %"control value 10.66" = alloca i64, align 8
  %"control value 10.67" = alloca i32, align 4
  %"control value 10.68" = alloca i64, align 8
  %"control value 10.69" = alloca i64, align 8
  %"control value 10.70" = alloca i8, align 1
  %"control value 10.71" = alloca i64, align 8
  %"control value 10.72" = alloca i64, align 8
  %"control value 10.73" = alloca i64, align 8
  %"control value 10.74" = alloca ptr, align 4
  %"control value 10.75" = alloca i64, align 8
  %"control value 10.76" = alloca ptr, align 4
  %"control value 10.77" = alloca i64, align 8
  %"control value 10.78" = alloca i64, align 8
  %"control value 10.79" = alloca i32, align 4
  %"control value 10.80" = alloca i32, align 4
  %"control value 10.81" = alloca i32, align 4
  %"control value 10.82" = alloca i64, align 8
  %"control value 10.83" = alloca i8, align 1
  %"control value 10.84" = alloca i64, align 8
  %"control value 10.85" = alloca i32, align 4
  %"control value 10.86" = alloca i64, align 8
  %"control value 10.87" = alloca ptr, align 4
  %"control value 10.88" = alloca i64, align 8
  %"control value 10.89" = alloca i64, align 8
  %"control value 10.90" = alloca i32, align 4
  %"control value 10.91" = alloca i32, align 4
  %"control value 10.92" = alloca i32, align 4
  %"control value 10.93" = alloca i64, align 8
  %"control value 10.94" = alloca i8, align 1
  %"control value 10.95" = alloca i64, align 8
  %"control value 10.96" = alloca i32, align 4
  %"control value 10.97" = alloca i64, align 8
  %"control value 10.98" = alloca i64, align 8
  %"control value 10.99" = alloca i8, align 1
  %"control value 10.100" = alloca i64, align 8
  %"control value 10.101" = alloca i64, align 8
  %"control value 10.102" = alloca i64, align 8
  %"control value 10.103" = alloca [16 x i8], align 8
  %"control value 10.104" = alloca ptr, align 4
  %"control value 10.105" = alloca ptr, align 4
  %"control value 10.106" = alloca ptr, align 4
  %"control value 10.107" = alloca i64, align 8
  %"control value 10.108" = alloca ptr, align 4
  %"control value 10.109" = alloca ptr, align 4
  %"control value 10.110" = alloca i64, align 8
  %"control value 10.111" = alloca ptr, align 4
  %"control value 10.112" = alloca ptr, align 4
  %"control value 10.113" = alloca ptr, align 4
  %"control value 10.114" = alloca ptr, align 4
  %"control value 10.115" = alloca ptr, align 4
  %"control value 10.116" = alloca i64, align 8
  %"control value 10.117" = alloca ptr, align 4
  %"control value 10.118" = alloca ptr, align 4
  %"control value 10.119" = alloca ptr, align 4
  %"control value 10.120" = alloca ptr, align 4
  %"control value 10.121" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store ptr %2, ptr %"aggregate value 10.0", align 1
  %3 = load i64, ptr %a, align 1
  store i64 %3, ptr %"control value 10.0", align 1
  store i64 4294967295, ptr %"control value 10.1", align 1
  %4 = load i64, ptr %"control value 10.0", align 1
  %5 = load i64, ptr %"control value 10.1", align 1
  %6 = and i64 %4, %5
  store i64 %6, ptr %"control value 10.2", align 1
  %7 = load i64, ptr %b, align 1
  store i64 %7, ptr %"control value 10.3", align 1
  store i64 4294967295, ptr %"control value 10.4", align 1
  %8 = load i64, ptr %"control value 10.3", align 1
  %9 = load i64, ptr %"control value 10.4", align 1
  %10 = and i64 %8, %9
  store i64 %10, ptr %"control value 10.5", align 1
  %11 = load i64, ptr %"control value 10.2", align 1
  %12 = load i64, ptr %"control value 10.5", align 1
  %13 = mul i64 %11, %12
  store i64 %13, ptr %"control value 10.6", align 1
  %14 = load i64, ptr %"control value 10.6", align 1
  store i64 %14, ptr %low, align 1
  %15 = load i64, ptr %a, align 1
  store i64 %15, ptr %"control value 10.7", align 1
  store i32 32, ptr %"control value 10.8", align 1
  %16 = load i32, ptr %"control value 10.8", align 1
  %17 = and i32 %16, 63
  store i32 %17, ptr %"control value 10.9", align 1
  %18 = load i32, ptr %"control value 10.9", align 1
  store i32 %18, ptr %"control value 10.10", align 1
  %19 = load i64, ptr %"control value 10.7", align 1
  store i64 %19, ptr %"control value 10.11", align 1
  br label %loop

loop:                                             ; preds = %valid, %entry
  %20 = load i32, ptr %"control value 10.10", align 1
  %21 = icmp eq i32 %20, 0
  %22 = zext i1 %21 to i8
  store i8 %22, ptr %"control value 10.12", align 1
  %23 = load i8, ptr %"control value 10.12", align 1
  %24 = icmp ne i8 %23, 0
  br i1 %24, label %if.body, label %if.else

loop.end:                                         ; preds = %if.body
  %25 = load i64, ptr %b, align 1
  store i64 %25, ptr %"control value 10.15", align 1
  store i64 4294967295, ptr %"control value 10.16", align 1
  %26 = load i64, ptr %"control value 10.15", align 1
  %27 = load i64, ptr %"control value 10.16", align 1
  %28 = and i64 %26, %27
  store i64 %28, ptr %"control value 10.17", align 1
  %29 = load i64, ptr %"control value 10.11", align 1
  %30 = load i64, ptr %"control value 10.17", align 1
  %31 = mul i64 %29, %30
  store i64 %31, ptr %"control value 10.18", align 1
  %32 = load i64, ptr %"control value 10.18", align 1
  store i64 %32, ptr %middle, align 1
  %33 = load i64, ptr %a, align 1
  store i64 %33, ptr %"control value 10.19", align 1
  store i64 4294967295, ptr %"control value 10.20", align 1
  %34 = load i64, ptr %"control value 10.19", align 1
  %35 = load i64, ptr %"control value 10.20", align 1
  %36 = and i64 %34, %35
  store i64 %36, ptr %"control value 10.21", align 1
  %37 = load i64, ptr %b, align 1
  store i64 %37, ptr %"control value 10.22", align 1
  store i32 32, ptr %"control value 10.23", align 1
  %38 = load i32, ptr %"control value 10.23", align 1
  %39 = and i32 %38, 63
  store i32 %39, ptr %"control value 10.24", align 1
  %40 = load i32, ptr %"control value 10.24", align 1
  store i32 %40, ptr %"control value 10.25", align 1
  %41 = load i64, ptr %"control value 10.22", align 1
  store i64 %41, ptr %"control value 10.26", align 1
  br label %loop1

if.body:                                          ; preds = %loop
  br label %loop.end

if.else:                                          ; preds = %loop
  br label %if.end

if.end:                                           ; preds = %if.else
  %42 = load i64, ptr %"control value 10.11", align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %if.end
  %43 = udiv i64 %42, 2
  store i64 %43, ptr %"control value 10.13", align 1
  %44 = load i64, ptr %"control value 10.13", align 1
  store i64 %44, ptr %"control value 10.11", align 1
  %45 = load i32, ptr %"control value 10.10", align 1
  %46 = sub i32 %45, 1
  store i32 %46, ptr %"control value 10.14", align 1
  %47 = load i32, ptr %"control value 10.14", align 1
  store i32 %47, ptr %"control value 10.10", align 1
  br label %loop

error:                                            ; preds = %if.end
  call void @tower_trap(ptr @15, i32 25911)
  unreachable

loop1:                                            ; preds = %valid6, %loop.end
  %48 = load i32, ptr %"control value 10.25", align 1
  %49 = icmp eq i32 %48, 0
  %50 = zext i1 %49 to i8
  store i8 %50, ptr %"control value 10.27", align 1
  %51 = load i8, ptr %"control value 10.27", align 1
  %52 = icmp ne i8 %51, 0
  br i1 %52, label %if.body3, label %if.else4

loop.end2:                                        ; preds = %if.body3
  %53 = load i64, ptr %"control value 10.21", align 1
  %54 = load i64, ptr %"control value 10.26", align 1
  %55 = mul i64 %53, %54
  store i64 %55, ptr %"control value 10.30", align 1
  %56 = load i64, ptr %"control value 10.30", align 1
  store i64 %56, ptr %other, align 1
  %57 = load i64, ptr %a, align 1
  store i64 %57, ptr %"control value 10.31", align 1
  store i32 32, ptr %"control value 10.32", align 1
  %58 = load i32, ptr %"control value 10.32", align 1
  %59 = and i32 %58, 63
  store i32 %59, ptr %"control value 10.33", align 1
  %60 = load i32, ptr %"control value 10.33", align 1
  store i32 %60, ptr %"control value 10.34", align 1
  %61 = load i64, ptr %"control value 10.31", align 1
  store i64 %61, ptr %"control value 10.35", align 1
  br label %loop8

if.body3:                                         ; preds = %loop1
  br label %loop.end2

if.else4:                                         ; preds = %loop1
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  %62 = load i64, ptr %"control value 10.26", align 1
  br i1 true, label %valid6, label %error7

valid6:                                           ; preds = %if.end5
  %63 = udiv i64 %62, 2
  store i64 %63, ptr %"control value 10.28", align 1
  %64 = load i64, ptr %"control value 10.28", align 1
  store i64 %64, ptr %"control value 10.26", align 1
  %65 = load i32, ptr %"control value 10.25", align 1
  %66 = sub i32 %65, 1
  store i32 %66, ptr %"control value 10.29", align 1
  %67 = load i32, ptr %"control value 10.29", align 1
  store i32 %67, ptr %"control value 10.25", align 1
  br label %loop1

error7:                                           ; preds = %if.end5
  call void @tower_trap(ptr @16, i32 25911)
  unreachable

loop8:                                            ; preds = %valid13, %loop.end2
  %68 = load i32, ptr %"control value 10.34", align 1
  %69 = icmp eq i32 %68, 0
  %70 = zext i1 %69 to i8
  store i8 %70, ptr %"control value 10.36", align 1
  %71 = load i8, ptr %"control value 10.36", align 1
  %72 = icmp ne i8 %71, 0
  br i1 %72, label %if.body10, label %if.else11

loop.end9:                                        ; preds = %if.body10
  %73 = load i64, ptr %b, align 1
  store i64 %73, ptr %"control value 10.39", align 1
  store i32 32, ptr %"control value 10.40", align 1
  %74 = load i32, ptr %"control value 10.40", align 1
  %75 = and i32 %74, 63
  store i32 %75, ptr %"control value 10.41", align 1
  %76 = load i32, ptr %"control value 10.41", align 1
  store i32 %76, ptr %"control value 10.42", align 1
  %77 = load i64, ptr %"control value 10.39", align 1
  store i64 %77, ptr %"control value 10.43", align 1
  br label %loop15

if.body10:                                        ; preds = %loop8
  br label %loop.end9

if.else11:                                        ; preds = %loop8
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %78 = load i64, ptr %"control value 10.35", align 1
  br i1 true, label %valid13, label %error14

valid13:                                          ; preds = %if.end12
  %79 = udiv i64 %78, 2
  store i64 %79, ptr %"control value 10.37", align 1
  %80 = load i64, ptr %"control value 10.37", align 1
  store i64 %80, ptr %"control value 10.35", align 1
  %81 = load i32, ptr %"control value 10.34", align 1
  %82 = sub i32 %81, 1
  store i32 %82, ptr %"control value 10.38", align 1
  %83 = load i32, ptr %"control value 10.38", align 1
  store i32 %83, ptr %"control value 10.34", align 1
  br label %loop8

error14:                                          ; preds = %if.end12
  call void @tower_trap(ptr @17, i32 25911)
  unreachable

loop15:                                           ; preds = %valid20, %loop.end9
  %84 = load i32, ptr %"control value 10.42", align 1
  %85 = icmp eq i32 %84, 0
  %86 = zext i1 %85 to i8
  store i8 %86, ptr %"control value 10.44", align 1
  %87 = load i8, ptr %"control value 10.44", align 1
  %88 = icmp ne i8 %87, 0
  br i1 %88, label %if.body17, label %if.else18

loop.end16:                                       ; preds = %if.body17
  %89 = load i64, ptr %"control value 10.35", align 1
  %90 = load i64, ptr %"control value 10.43", align 1
  %91 = mul i64 %89, %90
  store i64 %91, ptr %"control value 10.47", align 1
  %92 = load i64, ptr %"control value 10.47", align 1
  store i64 %92, ptr %high, align 1
  %93 = load i64, ptr %low, align 1
  store i64 %93, ptr %"control value 10.48", align 1
  %94 = load i64, ptr %middle, align 1
  store i64 %94, ptr %"control value 10.49", align 1
  store i32 32, ptr %"control value 10.50", align 1
  %95 = load i32, ptr %"control value 10.50", align 1
  %96 = and i32 %95, 63
  store i32 %96, ptr %"control value 10.51", align 1
  %97 = load i32, ptr %"control value 10.51", align 1
  store i32 %97, ptr %"control value 10.52", align 1
  %98 = load i64, ptr %"control value 10.49", align 1
  store i64 %98, ptr %"control value 10.53", align 1
  br label %loop22

if.body17:                                        ; preds = %loop15
  br label %loop.end16

if.else18:                                        ; preds = %loop15
  br label %if.end19

if.end19:                                         ; preds = %if.else18
  %99 = load i64, ptr %"control value 10.43", align 1
  br i1 true, label %valid20, label %error21

valid20:                                          ; preds = %if.end19
  %100 = udiv i64 %99, 2
  store i64 %100, ptr %"control value 10.45", align 1
  %101 = load i64, ptr %"control value 10.45", align 1
  store i64 %101, ptr %"control value 10.43", align 1
  %102 = load i32, ptr %"control value 10.42", align 1
  %103 = sub i32 %102, 1
  store i32 %103, ptr %"control value 10.46", align 1
  %104 = load i32, ptr %"control value 10.46", align 1
  store i32 %104, ptr %"control value 10.42", align 1
  br label %loop15

error21:                                          ; preds = %if.end19
  call void @tower_trap(ptr @18, i32 25911)
  unreachable

loop22:                                           ; preds = %if.end26, %loop.end16
  %105 = load i32, ptr %"control value 10.52", align 1
  %106 = icmp eq i32 %105, 0
  %107 = zext i1 %106 to i8
  store i8 %107, ptr %"control value 10.54", align 1
  %108 = load i8, ptr %"control value 10.54", align 1
  %109 = icmp ne i8 %108, 0
  br i1 %109, label %if.body24, label %if.else25

loop.end23:                                       ; preds = %if.body24
  %110 = load i64, ptr %"control value 10.48", align 1
  %111 = load i64, ptr %"control value 10.53", align 1
  %112 = add i64 %110, %111
  store i64 %112, ptr %"control value 10.57", align 1
  %113 = load i64, ptr %"control value 10.57", align 1
  store i64 %113, ptr %next, align 1
  store ptr %high, ptr %"control value 10.58", align 1
  %114 = load ptr, ptr %"control value 10.58", align 1
  %115 = load i64, ptr %114, align 1
  store i64 %115, ptr %"control value 10.59", align 1
  %116 = load i64, ptr %middle, align 1
  store i64 %116, ptr %"control value 10.60", align 1
  store i32 32, ptr %"control value 10.61", align 1
  %117 = load i32, ptr %"control value 10.61", align 1
  %118 = and i32 %117, 63
  store i32 %118, ptr %"control value 10.62", align 1
  %119 = load i32, ptr %"control value 10.62", align 1
  store i32 %119, ptr %"control value 10.63", align 1
  %120 = load i64, ptr %"control value 10.60", align 1
  store i64 %120, ptr %"control value 10.64", align 1
  br label %loop27

if.body24:                                        ; preds = %loop22
  br label %loop.end23

if.else25:                                        ; preds = %loop22
  br label %if.end26

if.end26:                                         ; preds = %if.else25
  %121 = load i64, ptr %"control value 10.53", align 1
  %122 = mul i64 %121, 2
  store i64 %122, ptr %"control value 10.55", align 1
  %123 = load i64, ptr %"control value 10.55", align 1
  store i64 %123, ptr %"control value 10.53", align 1
  %124 = load i32, ptr %"control value 10.52", align 1
  %125 = sub i32 %124, 1
  store i32 %125, ptr %"control value 10.56", align 1
  %126 = load i32, ptr %"control value 10.56", align 1
  store i32 %126, ptr %"control value 10.52", align 1
  br label %loop22

loop27:                                           ; preds = %valid32, %loop.end23
  %127 = load i32, ptr %"control value 10.63", align 1
  %128 = icmp eq i32 %127, 0
  %129 = zext i1 %128 to i8
  store i8 %129, ptr %"control value 10.65", align 1
  %130 = load i8, ptr %"control value 10.65", align 1
  %131 = icmp ne i8 %130, 0
  br i1 %131, label %if.body29, label %if.else30

loop.end28:                                       ; preds = %if.body29
  %132 = load i64, ptr %next, align 1
  store i64 %132, ptr %"control value 10.68", align 1
  %133 = load i64, ptr %low, align 1
  store i64 %133, ptr %"control value 10.69", align 1
  %134 = load i64, ptr %"control value 10.68", align 1
  %135 = load i64, ptr %"control value 10.69", align 1
  %136 = icmp ult i64 %134, %135
  %137 = zext i1 %136 to i8
  store i8 %137, ptr %"control value 10.70", align 1
  %138 = load i8, ptr %"control value 10.70", align 1
  %139 = zext i8 %138 to i64
  %140 = icmp ule i64 %139, -1
  %141 = and i1 true, %140
  br i1 %141, label %valid34, label %error35

if.body29:                                        ; preds = %loop27
  br label %loop.end28

if.else30:                                        ; preds = %loop27
  br label %if.end31

if.end31:                                         ; preds = %if.else30
  %142 = load i64, ptr %"control value 10.64", align 1
  br i1 true, label %valid32, label %error33

valid32:                                          ; preds = %if.end31
  %143 = udiv i64 %142, 2
  store i64 %143, ptr %"control value 10.66", align 1
  %144 = load i64, ptr %"control value 10.66", align 1
  store i64 %144, ptr %"control value 10.64", align 1
  %145 = load i32, ptr %"control value 10.63", align 1
  %146 = sub i32 %145, 1
  store i32 %146, ptr %"control value 10.67", align 1
  %147 = load i32, ptr %"control value 10.67", align 1
  store i32 %147, ptr %"control value 10.63", align 1
  br label %loop27

error33:                                          ; preds = %if.end31
  call void @tower_trap(ptr @19, i32 25911)
  unreachable

valid34:                                          ; preds = %loop.end28
  %148 = zext i8 %138 to i64
  store i64 %148, ptr %"control value 10.71", align 1
  %149 = load i64, ptr %"control value 10.64", align 1
  %150 = load i64, ptr %"control value 10.71", align 1
  %151 = add i64 %149, %150
  store i64 %151, ptr %"control value 10.72", align 1
  %152 = load i64, ptr %"control value 10.59", align 1
  %153 = load i64, ptr %"control value 10.72", align 1
  %154 = add i64 %152, %153
  store i64 %154, ptr %"control value 10.73", align 1
  %155 = load ptr, ptr %"control value 10.58", align 1
  %156 = load i64, ptr %"control value 10.73", align 1
  store i64 %156, ptr %155, align 1
  store ptr %low, ptr %"control value 10.74", align 1
  %157 = load i64, ptr %next, align 1
  store i64 %157, ptr %"control value 10.75", align 1
  %158 = load ptr, ptr %"control value 10.74", align 1
  %159 = load i64, ptr %"control value 10.75", align 1
  store i64 %159, ptr %158, align 1
  store ptr %next, ptr %"control value 10.76", align 1
  %160 = load i64, ptr %low, align 1
  store i64 %160, ptr %"control value 10.77", align 1
  %161 = load i64, ptr %other, align 1
  store i64 %161, ptr %"control value 10.78", align 1
  store i32 32, ptr %"control value 10.79", align 1
  %162 = load i32, ptr %"control value 10.79", align 1
  %163 = and i32 %162, 63
  store i32 %163, ptr %"control value 10.80", align 1
  %164 = load i32, ptr %"control value 10.80", align 1
  store i32 %164, ptr %"control value 10.81", align 1
  %165 = load i64, ptr %"control value 10.78", align 1
  store i64 %165, ptr %"control value 10.82", align 1
  br label %loop36

error35:                                          ; preds = %loop.end28
  call void @tower_trap(ptr @20, i32 25911)
  unreachable

loop36:                                           ; preds = %if.end40, %valid34
  %166 = load i32, ptr %"control value 10.81", align 1
  %167 = icmp eq i32 %166, 0
  %168 = zext i1 %167 to i8
  store i8 %168, ptr %"control value 10.83", align 1
  %169 = load i8, ptr %"control value 10.83", align 1
  %170 = icmp ne i8 %169, 0
  br i1 %170, label %if.body38, label %if.else39

loop.end37:                                       ; preds = %if.body38
  %171 = load i64, ptr %"control value 10.77", align 1
  %172 = load i64, ptr %"control value 10.82", align 1
  %173 = add i64 %171, %172
  store i64 %173, ptr %"control value 10.86", align 1
  %174 = load ptr, ptr %"control value 10.76", align 1
  %175 = load i64, ptr %"control value 10.86", align 1
  store i64 %175, ptr %174, align 1
  store ptr %high, ptr %"control value 10.87", align 1
  %176 = load ptr, ptr %"control value 10.87", align 1
  %177 = load i64, ptr %176, align 1
  store i64 %177, ptr %"control value 10.88", align 1
  %178 = load i64, ptr %other, align 1
  store i64 %178, ptr %"control value 10.89", align 1
  store i32 32, ptr %"control value 10.90", align 1
  %179 = load i32, ptr %"control value 10.90", align 1
  %180 = and i32 %179, 63
  store i32 %180, ptr %"control value 10.91", align 1
  %181 = load i32, ptr %"control value 10.91", align 1
  store i32 %181, ptr %"control value 10.92", align 1
  %182 = load i64, ptr %"control value 10.89", align 1
  store i64 %182, ptr %"control value 10.93", align 1
  br label %loop41

if.body38:                                        ; preds = %loop36
  br label %loop.end37

if.else39:                                        ; preds = %loop36
  br label %if.end40

if.end40:                                         ; preds = %if.else39
  %183 = load i64, ptr %"control value 10.82", align 1
  %184 = mul i64 %183, 2
  store i64 %184, ptr %"control value 10.84", align 1
  %185 = load i64, ptr %"control value 10.84", align 1
  store i64 %185, ptr %"control value 10.82", align 1
  %186 = load i32, ptr %"control value 10.81", align 1
  %187 = sub i32 %186, 1
  store i32 %187, ptr %"control value 10.85", align 1
  %188 = load i32, ptr %"control value 10.85", align 1
  store i32 %188, ptr %"control value 10.81", align 1
  br label %loop36

loop41:                                           ; preds = %valid46, %loop.end37
  %189 = load i32, ptr %"control value 10.92", align 1
  %190 = icmp eq i32 %189, 0
  %191 = zext i1 %190 to i8
  store i8 %191, ptr %"control value 10.94", align 1
  %192 = load i8, ptr %"control value 10.94", align 1
  %193 = icmp ne i8 %192, 0
  br i1 %193, label %if.body43, label %if.else44

loop.end42:                                       ; preds = %if.body43
  %194 = load i64, ptr %next, align 1
  store i64 %194, ptr %"control value 10.97", align 1
  %195 = load i64, ptr %low, align 1
  store i64 %195, ptr %"control value 10.98", align 1
  %196 = load i64, ptr %"control value 10.97", align 1
  %197 = load i64, ptr %"control value 10.98", align 1
  %198 = icmp ult i64 %196, %197
  %199 = zext i1 %198 to i8
  store i8 %199, ptr %"control value 10.99", align 1
  %200 = load i8, ptr %"control value 10.99", align 1
  %201 = zext i8 %200 to i64
  %202 = icmp ule i64 %201, -1
  %203 = and i1 true, %202
  br i1 %203, label %valid48, label %error49

if.body43:                                        ; preds = %loop41
  br label %loop.end42

if.else44:                                        ; preds = %loop41
  br label %if.end45

if.end45:                                         ; preds = %if.else44
  %204 = load i64, ptr %"control value 10.93", align 1
  br i1 true, label %valid46, label %error47

valid46:                                          ; preds = %if.end45
  %205 = udiv i64 %204, 2
  store i64 %205, ptr %"control value 10.95", align 1
  %206 = load i64, ptr %"control value 10.95", align 1
  store i64 %206, ptr %"control value 10.93", align 1
  %207 = load i32, ptr %"control value 10.92", align 1
  %208 = sub i32 %207, 1
  store i32 %208, ptr %"control value 10.96", align 1
  %209 = load i32, ptr %"control value 10.96", align 1
  store i32 %209, ptr %"control value 10.92", align 1
  br label %loop41

error47:                                          ; preds = %if.end45
  call void @tower_trap(ptr @21, i32 25911)
  unreachable

valid48:                                          ; preds = %loop.end42
  %210 = zext i8 %200 to i64
  store i64 %210, ptr %"control value 10.100", align 1
  %211 = load i64, ptr %"control value 10.93", align 1
  %212 = load i64, ptr %"control value 10.100", align 1
  %213 = add i64 %211, %212
  store i64 %213, ptr %"control value 10.101", align 1
  %214 = load i64, ptr %"control value 10.88", align 1
  %215 = load i64, ptr %"control value 10.101", align 1
  %216 = add i64 %214, %215
  store i64 %216, ptr %"control value 10.102", align 1
  %217 = load ptr, ptr %"control value 10.87", align 1
  %218 = load i64, ptr %"control value 10.102", align 1
  store i64 %218, ptr %217, align 1
  store ptr %"control value 10.103", ptr %"control value 10.104", align 1
  %219 = load ptr, ptr %"control value 10.104", align 1
  store ptr %219, ptr %"control value 10.105", align 1
  %220 = load ptr, ptr %"control value 10.105", align 1
  %221 = getelementptr i8, ptr %220, i32 0
  store ptr %221, ptr %"control value 10.106", align 1
  %222 = load i64, ptr %next, align 1
  store i64 %222, ptr %"control value 10.107", align 1
  %223 = load ptr, ptr %"control value 10.106", align 1
  %224 = load i64, ptr %"control value 10.107", align 1
  store i64 %224, ptr %223, align 1
  %225 = load ptr, ptr %"control value 10.104", align 1
  store ptr %225, ptr %"control value 10.108", align 1
  %226 = load ptr, ptr %"control value 10.108", align 1
  %227 = getelementptr i8, ptr %226, i32 8
  store ptr %227, ptr %"control value 10.109", align 1
  %228 = load i64, ptr %high, align 1
  store i64 %228, ptr %"control value 10.110", align 1
  %229 = load ptr, ptr %"control value 10.109", align 1
  %230 = load i64, ptr %"control value 10.110", align 1
  store i64 %230, ptr %229, align 1
  store ptr %"control value 10.103", ptr %"control value 10.111", align 1
  %231 = load ptr, ptr %"aggregate value 10.0", align 1
  store ptr %231, ptr %"control value 10.112", align 1
  %232 = load ptr, ptr %"control value 10.112", align 1
  %233 = getelementptr i8, ptr %232, i32 0
  store ptr %233, ptr %"control value 10.113", align 1
  %234 = load ptr, ptr %"control value 10.111", align 1
  store ptr %234, ptr %"control value 10.114", align 1
  %235 = load ptr, ptr %"control value 10.114", align 1
  %236 = getelementptr i8, ptr %235, i32 0
  store ptr %236, ptr %"control value 10.115", align 1
  %237 = load ptr, ptr %"control value 10.115", align 1
  %238 = load i64, ptr %237, align 1
  store i64 %238, ptr %"control value 10.116", align 1
  %239 = load ptr, ptr %"control value 10.113", align 1
  %240 = load i64, ptr %"control value 10.116", align 1
  store i64 %240, ptr %239, align 1
  %241 = load ptr, ptr %"aggregate value 10.0", align 1
  store ptr %241, ptr %"control value 10.117", align 1
  %242 = load ptr, ptr %"control value 10.117", align 1
  %243 = getelementptr i8, ptr %242, i32 8
  store ptr %243, ptr %"control value 10.118", align 1
  %244 = load ptr, ptr %"control value 10.111", align 1
  store ptr %244, ptr %"control value 10.119", align 1
  %245 = load ptr, ptr %"control value 10.119", align 1
  %246 = getelementptr i8, ptr %245, i32 8
  store ptr %246, ptr %"control value 10.120", align 1
  %247 = load ptr, ptr %"control value 10.120", align 1
  %248 = load i64, ptr %247, align 1
  store i64 %248, ptr %"control value 10.121", align 1
  %249 = load ptr, ptr %"control value 10.118", align 1
  %250 = load i64, ptr %"control value 10.121", align 1
  store i64 %250, ptr %249, align 1
  ret void

error49:                                          ; preds = %loop.end42
  call void @tower_trap(ptr @22, i32 25911)
  unreachable
}

define internal i64 @tower.fn.float_multiply_bits(i64 %0, i64 %1, ptr %2) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %left = alloca [24 x i8], align 8
  %right = alloca [24 x i8], align 8
  %negative = alloca i8, align 1
  %product = alloca [16 x i8], align 8
  %shift = alloca i32, align 4
  %extended = alloca i64, align 8
  %"aggregate value 11.0" = alloca ptr, align 4
  %"control value 11.0" = alloca ptr, align 4
  %"control value 11.1" = alloca [24 x i8], align 8
  %"control value 11.2" = alloca ptr, align 4
  %"control value 11.3" = alloca ptr, align 4
  %"control value 11.4" = alloca ptr, align 4
  %"control value 11.5" = alloca ptr, align 4
  %"control value 11.6" = alloca ptr, align 4
  %"control value 11.7" = alloca ptr, align 4
  %"control value 11.8" = alloca ptr, align 4
  %"control value 11.9" = alloca i32, align 4
  %"control value 11.10" = alloca ptr, align 4
  %"control value 11.11" = alloca ptr, align 4
  %"control value 11.12" = alloca ptr, align 4
  %"control value 11.13" = alloca ptr, align 4
  %"control value 11.14" = alloca i32, align 4
  %"control value 11.15" = alloca ptr, align 4
  %"control value 11.16" = alloca ptr, align 4
  %"control value 11.17" = alloca ptr, align 4
  %"control value 11.18" = alloca ptr, align 4
  %"control value 11.19" = alloca i64, align 8
  %"control value 11.20" = alloca ptr, align 4
  %"control value 11.21" = alloca ptr, align 4
  %"control value 11.22" = alloca ptr, align 4
  %"control value 11.23" = alloca ptr, align 4
  %"control value 11.24" = alloca i64, align 8
  %"control value 11.25" = alloca ptr, align 4
  %"control value 11.26" = alloca ptr, align 4
  %"control value 11.27" = alloca ptr, align 4
  %"control value 11.28" = alloca ptr, align 4
  %"control value 11.29" = alloca ptr, align 4
  %"control value 11.30" = alloca ptr, align 4
  %"control value 11.31" = alloca i32, align 4
  %"control value 11.32" = alloca ptr, align 4
  %"control value 11.33" = alloca ptr, align 4
  %"control value 11.34" = alloca ptr, align 4
  %"control value 11.35" = alloca ptr, align 4
  %"control value 11.36" = alloca i32, align 4
  %"control value 11.37" = alloca ptr, align 4
  %"control value 11.38" = alloca ptr, align 4
  %"control value 11.39" = alloca ptr, align 4
  %"control value 11.40" = alloca ptr, align 4
  %"control value 11.41" = alloca i64, align 8
  %"control value 11.42" = alloca ptr, align 4
  %"control value 11.43" = alloca ptr, align 4
  %"control value 11.44" = alloca ptr, align 4
  %"control value 11.45" = alloca ptr, align 4
  %"control value 11.46" = alloca i64, align 8
  %"control value 11.47" = alloca ptr, align 4
  %"control value 11.48" = alloca [24 x i8], align 8
  %"control value 11.49" = alloca i64, align 8
  %"control value 11.50" = alloca [24 x i8], align 8
  %"control value 11.51" = alloca ptr, align 4
  %"control value 11.52" = alloca ptr, align 4
  %"control value 11.53" = alloca ptr, align 4
  %"control value 11.54" = alloca ptr, align 4
  %"control value 11.55" = alloca ptr, align 4
  %"control value 11.56" = alloca ptr, align 4
  %"control value 11.57" = alloca i32, align 4
  %"control value 11.58" = alloca ptr, align 4
  %"control value 11.59" = alloca ptr, align 4
  %"control value 11.60" = alloca ptr, align 4
  %"control value 11.61" = alloca ptr, align 4
  %"control value 11.62" = alloca i32, align 4
  %"control value 11.63" = alloca ptr, align 4
  %"control value 11.64" = alloca ptr, align 4
  %"control value 11.65" = alloca ptr, align 4
  %"control value 11.66" = alloca ptr, align 4
  %"control value 11.67" = alloca i64, align 8
  %"control value 11.68" = alloca ptr, align 4
  %"control value 11.69" = alloca ptr, align 4
  %"control value 11.70" = alloca ptr, align 4
  %"control value 11.71" = alloca ptr, align 4
  %"control value 11.72" = alloca i64, align 8
  %"control value 11.73" = alloca ptr, align 4
  %"control value 11.74" = alloca ptr, align 4
  %"control value 11.75" = alloca ptr, align 4
  %"control value 11.76" = alloca ptr, align 4
  %"control value 11.77" = alloca ptr, align 4
  %"control value 11.78" = alloca ptr, align 4
  %"control value 11.79" = alloca ptr, align 4
  %"control value 11.80" = alloca ptr, align 4
  %"control value 11.81" = alloca i8, align 1
  %"control value 11.82" = alloca ptr, align 4
  %"control value 11.83" = alloca ptr, align 4
  %"control value 11.84" = alloca ptr, align 4
  %"control value 11.85" = alloca ptr, align 4
  %"control value 11.86" = alloca i32, align 4
  %"control value 11.87" = alloca ptr, align 4
  %"control value 11.88" = alloca ptr, align 4
  %"control value 11.89" = alloca ptr, align 4
  %"control value 11.90" = alloca ptr, align 4
  %"control value 11.91" = alloca i64, align 8
  %"control value 11.92" = alloca ptr, align 4
  %"control value 11.93" = alloca ptr, align 4
  %"control value 11.94" = alloca ptr, align 4
  %"control value 11.95" = alloca ptr, align 4
  %"control value 11.96" = alloca i32, align 4
  %"control value 11.97" = alloca ptr, align 4
  %"control value 11.98" = alloca [24 x i8], align 8
  %"control value 11.99" = alloca i64, align 8
  %"control value 11.100" = alloca [24 x i8], align 8
  %"control value 11.101" = alloca ptr, align 4
  %"control value 11.102" = alloca ptr, align 4
  %"control value 11.103" = alloca ptr, align 4
  %"control value 11.104" = alloca ptr, align 4
  %"control value 11.105" = alloca ptr, align 4
  %"control value 11.106" = alloca ptr, align 4
  %"control value 11.107" = alloca i32, align 4
  %"control value 11.108" = alloca ptr, align 4
  %"control value 11.109" = alloca ptr, align 4
  %"control value 11.110" = alloca ptr, align 4
  %"control value 11.111" = alloca ptr, align 4
  %"control value 11.112" = alloca i32, align 4
  %"control value 11.113" = alloca ptr, align 4
  %"control value 11.114" = alloca ptr, align 4
  %"control value 11.115" = alloca ptr, align 4
  %"control value 11.116" = alloca ptr, align 4
  %"control value 11.117" = alloca i64, align 8
  %"control value 11.118" = alloca ptr, align 4
  %"control value 11.119" = alloca ptr, align 4
  %"control value 11.120" = alloca ptr, align 4
  %"control value 11.121" = alloca ptr, align 4
  %"control value 11.122" = alloca i64, align 8
  %"control value 11.123" = alloca ptr, align 4
  %"control value 11.124" = alloca ptr, align 4
  %"control value 11.125" = alloca ptr, align 4
  %"control value 11.126" = alloca ptr, align 4
  %"control value 11.127" = alloca ptr, align 4
  %"control value 11.128" = alloca ptr, align 4
  %"control value 11.129" = alloca ptr, align 4
  %"control value 11.130" = alloca ptr, align 4
  %"control value 11.131" = alloca i8, align 1
  %"control value 11.132" = alloca ptr, align 4
  %"control value 11.133" = alloca ptr, align 4
  %"control value 11.134" = alloca ptr, align 4
  %"control value 11.135" = alloca ptr, align 4
  %"control value 11.136" = alloca i32, align 4
  %"control value 11.137" = alloca ptr, align 4
  %"control value 11.138" = alloca ptr, align 4
  %"control value 11.139" = alloca ptr, align 4
  %"control value 11.140" = alloca ptr, align 4
  %"control value 11.141" = alloca i64, align 8
  %"control value 11.142" = alloca ptr, align 4
  %"control value 11.143" = alloca ptr, align 4
  %"control value 11.144" = alloca ptr, align 4
  %"control value 11.145" = alloca ptr, align 4
  %"control value 11.146" = alloca i32, align 4
  %"control value 11.147" = alloca i8, align 1
  %"control value 11.148" = alloca i8, align 1
  %"control value 11.149" = alloca i8, align 1
  %"control value 11.150" = alloca i32, align 4
  %"control value 11.151" = alloca i8, align 1
  %"control value 11.152" = alloca i8, align 1
  %"control value 11.153" = alloca i32, align 4
  %"control value 11.154" = alloca i8, align 1
  %"control value 11.155" = alloca [24 x i8], align 8
  %"control value 11.156" = alloca ptr, align 4
  %"control value 11.157" = alloca ptr, align 4
  %"control value 11.158" = alloca ptr, align 4
  %"control value 11.159" = alloca ptr, align 4
  %"control value 11.160" = alloca ptr, align 4
  %"control value 11.161" = alloca ptr, align 4
  %"control value 11.162" = alloca i32, align 4
  %"control value 11.163" = alloca ptr, align 4
  %"control value 11.164" = alloca ptr, align 4
  %"control value 11.165" = alloca ptr, align 4
  %"control value 11.166" = alloca ptr, align 4
  %"control value 11.167" = alloca i32, align 4
  %"control value 11.168" = alloca ptr, align 4
  %"control value 11.169" = alloca ptr, align 4
  %"control value 11.170" = alloca ptr, align 4
  %"control value 11.171" = alloca ptr, align 4
  %"control value 11.172" = alloca i64, align 8
  %"control value 11.173" = alloca ptr, align 4
  %"control value 11.174" = alloca ptr, align 4
  %"control value 11.175" = alloca ptr, align 4
  %"control value 11.176" = alloca ptr, align 4
  %"control value 11.177" = alloca i64, align 8
  %"control value 11.178" = alloca ptr, align 4
  %"control value 11.179" = alloca i64, align 8
  %"control value 11.180" = alloca i32, align 4
  %"control value 11.181" = alloca i8, align 1
  %"control value 11.182" = alloca i8, align 1
  %"control value 11.183" = alloca i32, align 4
  %"control value 11.184" = alloca i8, align 1
  %"control value 11.185" = alloca i32, align 4
  %"control value 11.186" = alloca i8, align 1
  %"control value 11.187" = alloca i8, align 1
  %"control value 11.188" = alloca i32, align 4
  %"control value 11.189" = alloca i8, align 1
  %"control value 11.190" = alloca [24 x i8], align 8
  %"control value 11.191" = alloca ptr, align 4
  %"control value 11.192" = alloca ptr, align 4
  %"control value 11.193" = alloca ptr, align 4
  %"control value 11.194" = alloca ptr, align 4
  %"control value 11.195" = alloca ptr, align 4
  %"control value 11.196" = alloca ptr, align 4
  %"control value 11.197" = alloca i32, align 4
  %"control value 11.198" = alloca ptr, align 4
  %"control value 11.199" = alloca ptr, align 4
  %"control value 11.200" = alloca ptr, align 4
  %"control value 11.201" = alloca ptr, align 4
  %"control value 11.202" = alloca i32, align 4
  %"control value 11.203" = alloca ptr, align 4
  %"control value 11.204" = alloca ptr, align 4
  %"control value 11.205" = alloca ptr, align 4
  %"control value 11.206" = alloca ptr, align 4
  %"control value 11.207" = alloca i64, align 8
  %"control value 11.208" = alloca ptr, align 4
  %"control value 11.209" = alloca ptr, align 4
  %"control value 11.210" = alloca ptr, align 4
  %"control value 11.211" = alloca ptr, align 4
  %"control value 11.212" = alloca i64, align 8
  %"control value 11.213" = alloca ptr, align 4
  %"control value 11.214" = alloca i64, align 8
  %"control value 11.215" = alloca i64, align 8
  %"control value 11.216" = alloca i8, align 1
  %"control value 11.217" = alloca [24 x i8], align 8
  %"control value 11.218" = alloca ptr, align 4
  %"control value 11.219" = alloca ptr, align 4
  %"control value 11.220" = alloca ptr, align 4
  %"control value 11.221" = alloca ptr, align 4
  %"control value 11.222" = alloca ptr, align 4
  %"control value 11.223" = alloca ptr, align 4
  %"control value 11.224" = alloca i32, align 4
  %"control value 11.225" = alloca ptr, align 4
  %"control value 11.226" = alloca ptr, align 4
  %"control value 11.227" = alloca ptr, align 4
  %"control value 11.228" = alloca ptr, align 4
  %"control value 11.229" = alloca i32, align 4
  %"control value 11.230" = alloca ptr, align 4
  %"control value 11.231" = alloca ptr, align 4
  %"control value 11.232" = alloca ptr, align 4
  %"control value 11.233" = alloca ptr, align 4
  %"control value 11.234" = alloca i64, align 8
  %"control value 11.235" = alloca ptr, align 4
  %"control value 11.236" = alloca ptr, align 4
  %"control value 11.237" = alloca ptr, align 4
  %"control value 11.238" = alloca ptr, align 4
  %"control value 11.239" = alloca i64, align 8
  %"control value 11.240" = alloca ptr, align 4
  %"control value 11.241" = alloca i64, align 8
  %"control value 11.242" = alloca i32, align 4
  %"control value 11.243" = alloca i8, align 1
  %"control value 11.244" = alloca i8, align 1
  %"control value 11.245" = alloca i32, align 4
  %"control value 11.246" = alloca i8, align 1
  %"control value 11.247" = alloca i8, align 1
  %"control value 11.248" = alloca [24 x i8], align 8
  %"control value 11.249" = alloca ptr, align 4
  %"control value 11.250" = alloca ptr, align 4
  %"control value 11.251" = alloca ptr, align 4
  %"control value 11.252" = alloca ptr, align 4
  %"control value 11.253" = alloca ptr, align 4
  %"control value 11.254" = alloca ptr, align 4
  %"control value 11.255" = alloca i32, align 4
  %"control value 11.256" = alloca ptr, align 4
  %"control value 11.257" = alloca ptr, align 4
  %"control value 11.258" = alloca ptr, align 4
  %"control value 11.259" = alloca ptr, align 4
  %"control value 11.260" = alloca i32, align 4
  %"control value 11.261" = alloca ptr, align 4
  %"control value 11.262" = alloca ptr, align 4
  %"control value 11.263" = alloca ptr, align 4
  %"control value 11.264" = alloca ptr, align 4
  %"control value 11.265" = alloca i64, align 8
  %"control value 11.266" = alloca ptr, align 4
  %"control value 11.267" = alloca ptr, align 4
  %"control value 11.268" = alloca ptr, align 4
  %"control value 11.269" = alloca ptr, align 4
  %"control value 11.270" = alloca i64, align 8
  %"control value 11.271" = alloca ptr, align 4
  %"control value 11.272" = alloca i64, align 8
  %"control value 11.273" = alloca ptr, align 4
  %"control value 11.274" = alloca [16 x i8], align 8
  %"control value 11.275" = alloca i64, align 8
  %"control value 11.276" = alloca i64, align 8
  %"control value 11.277" = alloca ptr, align 4
  %"control value 11.278" = alloca ptr, align 4
  %"control value 11.279" = alloca ptr, align 4
  %"control value 11.280" = alloca ptr, align 4
  %"control value 11.281" = alloca ptr, align 4
  %"control value 11.282" = alloca ptr, align 4
  %"control value 11.283" = alloca ptr, align 4
  %"control value 11.284" = alloca i64, align 8
  %"control value 11.285" = alloca ptr, align 4
  %"control value 11.286" = alloca ptr, align 4
  %"control value 11.287" = alloca ptr, align 4
  %"control value 11.288" = alloca ptr, align 4
  %"control value 11.289" = alloca i64, align 8
  %"control value 11.290" = alloca i32, align 4
  %"control value 11.291" = alloca i32, align 4
  %"control value 11.292" = alloca i32, align 4
  %"control value 11.293" = alloca i64, align 8
  %"control value 11.294" = alloca i32, align 4
  %"control value 11.295" = alloca i32, align 4
  %"control value 11.296" = alloca i32, align 4
  %"control value 11.297" = alloca i32, align 4
  %"control value 11.298" = alloca i32, align 4
  %"control value 11.299" = alloca i64, align 8
  %"control value 11.300" = alloca i8, align 1
  %"control value 11.301" = alloca i64, align 8
  %"control value 11.302" = alloca i32, align 4
  %"control value 11.303" = alloca i64, align 8
  %"control value 11.304" = alloca i32, align 4
  %"control value 11.305" = alloca i64, align 8
  %"control value 11.306" = alloca i64, align 8
  %"control value 11.307" = alloca i8, align 1
  %"control value 11.308" = alloca i32, align 4
  %"control value 11.309" = alloca i32, align 4
  %"control value 11.310" = alloca i32, align 4
  %"control value 11.311" = alloca i64, align 8
  %"control value 11.312" = alloca [24 x i8], align 8
  %"control value 11.313" = alloca ptr, align 4
  %"control value 11.314" = alloca ptr, align 4
  %"control value 11.315" = alloca ptr, align 4
  %"control value 11.316" = alloca ptr, align 4
  %"control value 11.317" = alloca ptr, align 4
  %"control value 11.318" = alloca ptr, align 4
  %"control value 11.319" = alloca i32, align 4
  %"control value 11.320" = alloca ptr, align 4
  %"control value 11.321" = alloca ptr, align 4
  %"control value 11.322" = alloca ptr, align 4
  %"control value 11.323" = alloca ptr, align 4
  %"control value 11.324" = alloca i32, align 4
  %"control value 11.325" = alloca ptr, align 4
  %"control value 11.326" = alloca ptr, align 4
  %"control value 11.327" = alloca ptr, align 4
  %"control value 11.328" = alloca ptr, align 4
  %"control value 11.329" = alloca i64, align 8
  %"control value 11.330" = alloca ptr, align 4
  %"control value 11.331" = alloca ptr, align 4
  %"control value 11.332" = alloca ptr, align 4
  %"control value 11.333" = alloca ptr, align 4
  %"control value 11.334" = alloca i64, align 8
  %"control value 11.335" = alloca ptr, align 4
  %"control value 11.336" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store ptr %2, ptr %"aggregate value 11.0", align 1
  store ptr %layout, ptr %"control value 11.0", align 1
  %3 = load ptr, ptr %"aggregate value 11.0", align 1
  store ptr %3, ptr %"control value 11.2", align 1
  store ptr %"control value 11.1", ptr %"control value 11.3", align 1
  %4 = load ptr, ptr %"control value 11.2", align 1
  store ptr %4, ptr %"control value 11.4", align 1
  %5 = load ptr, ptr %"control value 11.3", align 1
  store ptr %5, ptr %"control value 11.5", align 1
  %6 = load ptr, ptr %"control value 11.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 11.6", align 1
  %8 = load ptr, ptr %"control value 11.4", align 1
  store ptr %8, ptr %"control value 11.7", align 1
  %9 = load ptr, ptr %"control value 11.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 11.8", align 1
  %11 = load ptr, ptr %"control value 11.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 11.9", align 1
  %13 = load ptr, ptr %"control value 11.6", align 1
  %14 = load i32, ptr %"control value 11.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 11.3", align 1
  store ptr %15, ptr %"control value 11.10", align 1
  %16 = load ptr, ptr %"control value 11.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 11.11", align 1
  %18 = load ptr, ptr %"control value 11.4", align 1
  store ptr %18, ptr %"control value 11.12", align 1
  %19 = load ptr, ptr %"control value 11.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 11.13", align 1
  %21 = load ptr, ptr %"control value 11.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 11.14", align 1
  %23 = load ptr, ptr %"control value 11.11", align 1
  %24 = load i32, ptr %"control value 11.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 11.3", align 1
  store ptr %25, ptr %"control value 11.15", align 1
  %26 = load ptr, ptr %"control value 11.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 11.16", align 1
  %28 = load ptr, ptr %"control value 11.4", align 1
  store ptr %28, ptr %"control value 11.17", align 1
  %29 = load ptr, ptr %"control value 11.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 11.18", align 1
  %31 = load ptr, ptr %"control value 11.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 11.19", align 1
  %33 = load ptr, ptr %"control value 11.16", align 1
  %34 = load i64, ptr %"control value 11.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 11.3", align 1
  store ptr %35, ptr %"control value 11.20", align 1
  %36 = load ptr, ptr %"control value 11.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 11.21", align 1
  %38 = load ptr, ptr %"control value 11.4", align 1
  store ptr %38, ptr %"control value 11.22", align 1
  %39 = load ptr, ptr %"control value 11.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 11.23", align 1
  %41 = load ptr, ptr %"control value 11.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 11.24", align 1
  %43 = load ptr, ptr %"control value 11.21", align 1
  %44 = load i64, ptr %"control value 11.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 11.0", align 1
  store ptr %45, ptr %"control value 11.25", align 1
  store ptr %"control value 11.1", ptr %"control value 11.26", align 1
  %46 = load ptr, ptr %"control value 11.25", align 1
  store ptr %46, ptr %"control value 11.27", align 1
  %47 = load ptr, ptr %"control value 11.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 11.28", align 1
  %49 = load ptr, ptr %"control value 11.26", align 1
  store ptr %49, ptr %"control value 11.29", align 1
  %50 = load ptr, ptr %"control value 11.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 11.30", align 1
  %52 = load ptr, ptr %"control value 11.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 11.31", align 1
  %54 = load ptr, ptr %"control value 11.28", align 1
  %55 = load i32, ptr %"control value 11.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 11.25", align 1
  store ptr %56, ptr %"control value 11.32", align 1
  %57 = load ptr, ptr %"control value 11.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 11.33", align 1
  %59 = load ptr, ptr %"control value 11.26", align 1
  store ptr %59, ptr %"control value 11.34", align 1
  %60 = load ptr, ptr %"control value 11.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 11.35", align 1
  %62 = load ptr, ptr %"control value 11.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 11.36", align 1
  %64 = load ptr, ptr %"control value 11.33", align 1
  %65 = load i32, ptr %"control value 11.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 11.25", align 1
  store ptr %66, ptr %"control value 11.37", align 1
  %67 = load ptr, ptr %"control value 11.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 11.38", align 1
  %69 = load ptr, ptr %"control value 11.26", align 1
  store ptr %69, ptr %"control value 11.39", align 1
  %70 = load ptr, ptr %"control value 11.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 11.40", align 1
  %72 = load ptr, ptr %"control value 11.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 11.41", align 1
  %74 = load ptr, ptr %"control value 11.38", align 1
  %75 = load i64, ptr %"control value 11.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 11.25", align 1
  store ptr %76, ptr %"control value 11.42", align 1
  %77 = load ptr, ptr %"control value 11.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 11.43", align 1
  %79 = load ptr, ptr %"control value 11.26", align 1
  store ptr %79, ptr %"control value 11.44", align 1
  %80 = load ptr, ptr %"control value 11.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 11.45", align 1
  %82 = load ptr, ptr %"control value 11.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 11.46", align 1
  %84 = load ptr, ptr %"control value 11.43", align 1
  %85 = load i64, ptr %"control value 11.46", align 1
  store i64 %85, ptr %84, align 1
  store ptr %left, ptr %"control value 11.47", align 1
  %86 = load i64, ptr %a, align 1
  store i64 %86, ptr %"control value 11.49", align 1
  store ptr %"control value 11.50", ptr %"control value 11.51", align 1
  store ptr %layout, ptr %"control value 11.52", align 1
  %87 = load ptr, ptr %"control value 11.51", align 1
  store ptr %87, ptr %"control value 11.53", align 1
  %88 = load ptr, ptr %"control value 11.53", align 1
  %89 = getelementptr i8, ptr %88, i32 0
  store ptr %89, ptr %"control value 11.54", align 1
  %90 = load ptr, ptr %"control value 11.52", align 1
  store ptr %90, ptr %"control value 11.55", align 1
  %91 = load ptr, ptr %"control value 11.55", align 1
  %92 = getelementptr i8, ptr %91, i32 0
  store ptr %92, ptr %"control value 11.56", align 1
  %93 = load ptr, ptr %"control value 11.56", align 1
  %94 = load i32, ptr %93, align 1
  store i32 %94, ptr %"control value 11.57", align 1
  %95 = load ptr, ptr %"control value 11.54", align 1
  %96 = load i32, ptr %"control value 11.57", align 1
  store i32 %96, ptr %95, align 1
  %97 = load ptr, ptr %"control value 11.51", align 1
  store ptr %97, ptr %"control value 11.58", align 1
  %98 = load ptr, ptr %"control value 11.58", align 1
  %99 = getelementptr i8, ptr %98, i32 4
  store ptr %99, ptr %"control value 11.59", align 1
  %100 = load ptr, ptr %"control value 11.52", align 1
  store ptr %100, ptr %"control value 11.60", align 1
  %101 = load ptr, ptr %"control value 11.60", align 1
  %102 = getelementptr i8, ptr %101, i32 4
  store ptr %102, ptr %"control value 11.61", align 1
  %103 = load ptr, ptr %"control value 11.61", align 1
  %104 = load i32, ptr %103, align 1
  store i32 %104, ptr %"control value 11.62", align 1
  %105 = load ptr, ptr %"control value 11.59", align 1
  %106 = load i32, ptr %"control value 11.62", align 1
  store i32 %106, ptr %105, align 1
  %107 = load ptr, ptr %"control value 11.51", align 1
  store ptr %107, ptr %"control value 11.63", align 1
  %108 = load ptr, ptr %"control value 11.63", align 1
  %109 = getelementptr i8, ptr %108, i32 8
  store ptr %109, ptr %"control value 11.64", align 1
  %110 = load ptr, ptr %"control value 11.52", align 1
  store ptr %110, ptr %"control value 11.65", align 1
  %111 = load ptr, ptr %"control value 11.65", align 1
  %112 = getelementptr i8, ptr %111, i32 8
  store ptr %112, ptr %"control value 11.66", align 1
  %113 = load ptr, ptr %"control value 11.66", align 1
  %114 = load i64, ptr %113, align 1
  store i64 %114, ptr %"control value 11.67", align 1
  %115 = load ptr, ptr %"control value 11.64", align 1
  %116 = load i64, ptr %"control value 11.67", align 1
  store i64 %116, ptr %115, align 1
  %117 = load ptr, ptr %"control value 11.51", align 1
  store ptr %117, ptr %"control value 11.68", align 1
  %118 = load ptr, ptr %"control value 11.68", align 1
  %119 = getelementptr i8, ptr %118, i32 16
  store ptr %119, ptr %"control value 11.69", align 1
  %120 = load ptr, ptr %"control value 11.52", align 1
  store ptr %120, ptr %"control value 11.70", align 1
  %121 = load ptr, ptr %"control value 11.70", align 1
  %122 = getelementptr i8, ptr %121, i32 16
  store ptr %122, ptr %"control value 11.71", align 1
  %123 = load ptr, ptr %"control value 11.71", align 1
  %124 = load i64, ptr %123, align 1
  store i64 %124, ptr %"control value 11.72", align 1
  %125 = load ptr, ptr %"control value 11.69", align 1
  %126 = load i64, ptr %"control value 11.72", align 1
  store i64 %126, ptr %125, align 1
  store ptr %"control value 11.50", ptr %"control value 11.73", align 1
  store ptr %"control value 11.48", ptr %"control value 11.74", align 1
  %127 = load i64, ptr %"control value 11.49", align 1
  %128 = load ptr, ptr %"control value 11.73", align 1
  %129 = load ptr, ptr %"control value 11.74", align 1
  call void @tower.fn.float_unpack(i64 %127, ptr %128, ptr %129)
  %130 = load ptr, ptr %"control value 11.47", align 1
  store ptr %130, ptr %"control value 11.75", align 1
  store ptr %"control value 11.48", ptr %"control value 11.76", align 1
  %131 = load ptr, ptr %"control value 11.75", align 1
  store ptr %131, ptr %"control value 11.77", align 1
  %132 = load ptr, ptr %"control value 11.77", align 1
  %133 = getelementptr i8, ptr %132, i32 0
  store ptr %133, ptr %"control value 11.78", align 1
  %134 = load ptr, ptr %"control value 11.76", align 1
  store ptr %134, ptr %"control value 11.79", align 1
  %135 = load ptr, ptr %"control value 11.79", align 1
  %136 = getelementptr i8, ptr %135, i32 0
  store ptr %136, ptr %"control value 11.80", align 1
  %137 = load ptr, ptr %"control value 11.80", align 1
  %138 = load i8, ptr %137, align 1
  store i8 %138, ptr %"control value 11.81", align 1
  %139 = load ptr, ptr %"control value 11.78", align 1
  %140 = load i8, ptr %"control value 11.81", align 1
  store i8 %140, ptr %139, align 1
  %141 = load ptr, ptr %"control value 11.75", align 1
  store ptr %141, ptr %"control value 11.82", align 1
  %142 = load ptr, ptr %"control value 11.82", align 1
  %143 = getelementptr i8, ptr %142, i32 4
  store ptr %143, ptr %"control value 11.83", align 1
  %144 = load ptr, ptr %"control value 11.76", align 1
  store ptr %144, ptr %"control value 11.84", align 1
  %145 = load ptr, ptr %"control value 11.84", align 1
  %146 = getelementptr i8, ptr %145, i32 4
  store ptr %146, ptr %"control value 11.85", align 1
  %147 = load ptr, ptr %"control value 11.85", align 1
  %148 = load i32, ptr %147, align 1
  store i32 %148, ptr %"control value 11.86", align 1
  %149 = load ptr, ptr %"control value 11.83", align 1
  %150 = load i32, ptr %"control value 11.86", align 1
  store i32 %150, ptr %149, align 1
  %151 = load ptr, ptr %"control value 11.75", align 1
  store ptr %151, ptr %"control value 11.87", align 1
  %152 = load ptr, ptr %"control value 11.87", align 1
  %153 = getelementptr i8, ptr %152, i32 8
  store ptr %153, ptr %"control value 11.88", align 1
  %154 = load ptr, ptr %"control value 11.76", align 1
  store ptr %154, ptr %"control value 11.89", align 1
  %155 = load ptr, ptr %"control value 11.89", align 1
  %156 = getelementptr i8, ptr %155, i32 8
  store ptr %156, ptr %"control value 11.90", align 1
  %157 = load ptr, ptr %"control value 11.90", align 1
  %158 = load i64, ptr %157, align 1
  store i64 %158, ptr %"control value 11.91", align 1
  %159 = load ptr, ptr %"control value 11.88", align 1
  %160 = load i64, ptr %"control value 11.91", align 1
  store i64 %160, ptr %159, align 1
  %161 = load ptr, ptr %"control value 11.75", align 1
  store ptr %161, ptr %"control value 11.92", align 1
  %162 = load ptr, ptr %"control value 11.92", align 1
  %163 = getelementptr i8, ptr %162, i32 16
  store ptr %163, ptr %"control value 11.93", align 1
  %164 = load ptr, ptr %"control value 11.76", align 1
  store ptr %164, ptr %"control value 11.94", align 1
  %165 = load ptr, ptr %"control value 11.94", align 1
  %166 = getelementptr i8, ptr %165, i32 16
  store ptr %166, ptr %"control value 11.95", align 1
  %167 = load ptr, ptr %"control value 11.95", align 1
  %168 = load i32, ptr %167, align 1
  store i32 %168, ptr %"control value 11.96", align 1
  %169 = load ptr, ptr %"control value 11.93", align 1
  %170 = load i32, ptr %"control value 11.96", align 1
  store i32 %170, ptr %169, align 1
  store ptr %right, ptr %"control value 11.97", align 1
  %171 = load i64, ptr %b, align 1
  store i64 %171, ptr %"control value 11.99", align 1
  store ptr %"control value 11.100", ptr %"control value 11.101", align 1
  store ptr %layout, ptr %"control value 11.102", align 1
  %172 = load ptr, ptr %"control value 11.101", align 1
  store ptr %172, ptr %"control value 11.103", align 1
  %173 = load ptr, ptr %"control value 11.103", align 1
  %174 = getelementptr i8, ptr %173, i32 0
  store ptr %174, ptr %"control value 11.104", align 1
  %175 = load ptr, ptr %"control value 11.102", align 1
  store ptr %175, ptr %"control value 11.105", align 1
  %176 = load ptr, ptr %"control value 11.105", align 1
  %177 = getelementptr i8, ptr %176, i32 0
  store ptr %177, ptr %"control value 11.106", align 1
  %178 = load ptr, ptr %"control value 11.106", align 1
  %179 = load i32, ptr %178, align 1
  store i32 %179, ptr %"control value 11.107", align 1
  %180 = load ptr, ptr %"control value 11.104", align 1
  %181 = load i32, ptr %"control value 11.107", align 1
  store i32 %181, ptr %180, align 1
  %182 = load ptr, ptr %"control value 11.101", align 1
  store ptr %182, ptr %"control value 11.108", align 1
  %183 = load ptr, ptr %"control value 11.108", align 1
  %184 = getelementptr i8, ptr %183, i32 4
  store ptr %184, ptr %"control value 11.109", align 1
  %185 = load ptr, ptr %"control value 11.102", align 1
  store ptr %185, ptr %"control value 11.110", align 1
  %186 = load ptr, ptr %"control value 11.110", align 1
  %187 = getelementptr i8, ptr %186, i32 4
  store ptr %187, ptr %"control value 11.111", align 1
  %188 = load ptr, ptr %"control value 11.111", align 1
  %189 = load i32, ptr %188, align 1
  store i32 %189, ptr %"control value 11.112", align 1
  %190 = load ptr, ptr %"control value 11.109", align 1
  %191 = load i32, ptr %"control value 11.112", align 1
  store i32 %191, ptr %190, align 1
  %192 = load ptr, ptr %"control value 11.101", align 1
  store ptr %192, ptr %"control value 11.113", align 1
  %193 = load ptr, ptr %"control value 11.113", align 1
  %194 = getelementptr i8, ptr %193, i32 8
  store ptr %194, ptr %"control value 11.114", align 1
  %195 = load ptr, ptr %"control value 11.102", align 1
  store ptr %195, ptr %"control value 11.115", align 1
  %196 = load ptr, ptr %"control value 11.115", align 1
  %197 = getelementptr i8, ptr %196, i32 8
  store ptr %197, ptr %"control value 11.116", align 1
  %198 = load ptr, ptr %"control value 11.116", align 1
  %199 = load i64, ptr %198, align 1
  store i64 %199, ptr %"control value 11.117", align 1
  %200 = load ptr, ptr %"control value 11.114", align 1
  %201 = load i64, ptr %"control value 11.117", align 1
  store i64 %201, ptr %200, align 1
  %202 = load ptr, ptr %"control value 11.101", align 1
  store ptr %202, ptr %"control value 11.118", align 1
  %203 = load ptr, ptr %"control value 11.118", align 1
  %204 = getelementptr i8, ptr %203, i32 16
  store ptr %204, ptr %"control value 11.119", align 1
  %205 = load ptr, ptr %"control value 11.102", align 1
  store ptr %205, ptr %"control value 11.120", align 1
  %206 = load ptr, ptr %"control value 11.120", align 1
  %207 = getelementptr i8, ptr %206, i32 16
  store ptr %207, ptr %"control value 11.121", align 1
  %208 = load ptr, ptr %"control value 11.121", align 1
  %209 = load i64, ptr %208, align 1
  store i64 %209, ptr %"control value 11.122", align 1
  %210 = load ptr, ptr %"control value 11.119", align 1
  %211 = load i64, ptr %"control value 11.122", align 1
  store i64 %211, ptr %210, align 1
  store ptr %"control value 11.100", ptr %"control value 11.123", align 1
  store ptr %"control value 11.98", ptr %"control value 11.124", align 1
  %212 = load i64, ptr %"control value 11.99", align 1
  %213 = load ptr, ptr %"control value 11.123", align 1
  %214 = load ptr, ptr %"control value 11.124", align 1
  call void @tower.fn.float_unpack(i64 %212, ptr %213, ptr %214)
  %215 = load ptr, ptr %"control value 11.97", align 1
  store ptr %215, ptr %"control value 11.125", align 1
  store ptr %"control value 11.98", ptr %"control value 11.126", align 1
  %216 = load ptr, ptr %"control value 11.125", align 1
  store ptr %216, ptr %"control value 11.127", align 1
  %217 = load ptr, ptr %"control value 11.127", align 1
  %218 = getelementptr i8, ptr %217, i32 0
  store ptr %218, ptr %"control value 11.128", align 1
  %219 = load ptr, ptr %"control value 11.126", align 1
  store ptr %219, ptr %"control value 11.129", align 1
  %220 = load ptr, ptr %"control value 11.129", align 1
  %221 = getelementptr i8, ptr %220, i32 0
  store ptr %221, ptr %"control value 11.130", align 1
  %222 = load ptr, ptr %"control value 11.130", align 1
  %223 = load i8, ptr %222, align 1
  store i8 %223, ptr %"control value 11.131", align 1
  %224 = load ptr, ptr %"control value 11.128", align 1
  %225 = load i8, ptr %"control value 11.131", align 1
  store i8 %225, ptr %224, align 1
  %226 = load ptr, ptr %"control value 11.125", align 1
  store ptr %226, ptr %"control value 11.132", align 1
  %227 = load ptr, ptr %"control value 11.132", align 1
  %228 = getelementptr i8, ptr %227, i32 4
  store ptr %228, ptr %"control value 11.133", align 1
  %229 = load ptr, ptr %"control value 11.126", align 1
  store ptr %229, ptr %"control value 11.134", align 1
  %230 = load ptr, ptr %"control value 11.134", align 1
  %231 = getelementptr i8, ptr %230, i32 4
  store ptr %231, ptr %"control value 11.135", align 1
  %232 = load ptr, ptr %"control value 11.135", align 1
  %233 = load i32, ptr %232, align 1
  store i32 %233, ptr %"control value 11.136", align 1
  %234 = load ptr, ptr %"control value 11.133", align 1
  %235 = load i32, ptr %"control value 11.136", align 1
  store i32 %235, ptr %234, align 1
  %236 = load ptr, ptr %"control value 11.125", align 1
  store ptr %236, ptr %"control value 11.137", align 1
  %237 = load ptr, ptr %"control value 11.137", align 1
  %238 = getelementptr i8, ptr %237, i32 8
  store ptr %238, ptr %"control value 11.138", align 1
  %239 = load ptr, ptr %"control value 11.126", align 1
  store ptr %239, ptr %"control value 11.139", align 1
  %240 = load ptr, ptr %"control value 11.139", align 1
  %241 = getelementptr i8, ptr %240, i32 8
  store ptr %241, ptr %"control value 11.140", align 1
  %242 = load ptr, ptr %"control value 11.140", align 1
  %243 = load i64, ptr %242, align 1
  store i64 %243, ptr %"control value 11.141", align 1
  %244 = load ptr, ptr %"control value 11.138", align 1
  %245 = load i64, ptr %"control value 11.141", align 1
  store i64 %245, ptr %244, align 1
  %246 = load ptr, ptr %"control value 11.125", align 1
  store ptr %246, ptr %"control value 11.142", align 1
  %247 = load ptr, ptr %"control value 11.142", align 1
  %248 = getelementptr i8, ptr %247, i32 16
  store ptr %248, ptr %"control value 11.143", align 1
  %249 = load ptr, ptr %"control value 11.126", align 1
  store ptr %249, ptr %"control value 11.144", align 1
  %250 = load ptr, ptr %"control value 11.144", align 1
  %251 = getelementptr i8, ptr %250, i32 16
  store ptr %251, ptr %"control value 11.145", align 1
  %252 = load ptr, ptr %"control value 11.145", align 1
  %253 = load i32, ptr %252, align 1
  store i32 %253, ptr %"control value 11.146", align 1
  %254 = load ptr, ptr %"control value 11.143", align 1
  %255 = load i32, ptr %"control value 11.146", align 1
  store i32 %255, ptr %254, align 1
  %256 = getelementptr i8, ptr %left, i32 0
  %257 = load i8, ptr %256, align 1
  store i8 %257, ptr %"control value 11.147", align 1
  %258 = getelementptr i8, ptr %right, i32 0
  %259 = load i8, ptr %258, align 1
  store i8 %259, ptr %"control value 11.148", align 1
  %260 = load i8, ptr %"control value 11.147", align 1
  %261 = load i8, ptr %"control value 11.148", align 1
  %262 = icmp ne i8 %260, %261
  %263 = zext i1 %262 to i8
  store i8 %263, ptr %"control value 11.149", align 1
  %264 = load i8, ptr %"control value 11.149", align 1
  store i8 %264, ptr %negative, align 1
  %265 = getelementptr i8, ptr %left, i32 4
  %266 = load i32, ptr %265, align 1
  store i32 %266, ptr %"control value 11.150", align 1
  %267 = load i32, ptr %"control value 11.150", align 1
  %268 = icmp eq i32 %267, 3
  %269 = zext i1 %268 to i8
  store i8 %269, ptr %"control value 11.151", align 1
  %270 = load i8, ptr %"control value 11.151", align 1
  store i8 %270, ptr %"control value 11.152", align 1
  %271 = load i8, ptr %"control value 11.151", align 1
  %272 = icmp ne i8 %271, 0
  br i1 %272, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %273 = getelementptr i8, ptr %right, i32 4
  %274 = load i32, ptr %273, align 1
  store i32 %274, ptr %"control value 11.153", align 1
  %275 = load i32, ptr %"control value 11.153", align 1
  %276 = icmp eq i32 %275, 3
  %277 = zext i1 %276 to i8
  store i8 %277, ptr %"control value 11.154", align 1
  %278 = load i8, ptr %"control value 11.154", align 1
  store i8 %278, ptr %"control value 11.152", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %279 = load i8, ptr %"control value 11.152", align 1
  %280 = icmp ne i8 %279, 0
  br i1 %280, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  store ptr %"control value 11.155", ptr %"control value 11.156", align 1
  store ptr %layout, ptr %"control value 11.157", align 1
  %281 = load ptr, ptr %"control value 11.156", align 1
  store ptr %281, ptr %"control value 11.158", align 1
  %282 = load ptr, ptr %"control value 11.158", align 1
  %283 = getelementptr i8, ptr %282, i32 0
  store ptr %283, ptr %"control value 11.159", align 1
  %284 = load ptr, ptr %"control value 11.157", align 1
  store ptr %284, ptr %"control value 11.160", align 1
  %285 = load ptr, ptr %"control value 11.160", align 1
  %286 = getelementptr i8, ptr %285, i32 0
  store ptr %286, ptr %"control value 11.161", align 1
  %287 = load ptr, ptr %"control value 11.161", align 1
  %288 = load i32, ptr %287, align 1
  store i32 %288, ptr %"control value 11.162", align 1
  %289 = load ptr, ptr %"control value 11.159", align 1
  %290 = load i32, ptr %"control value 11.162", align 1
  store i32 %290, ptr %289, align 1
  %291 = load ptr, ptr %"control value 11.156", align 1
  store ptr %291, ptr %"control value 11.163", align 1
  %292 = load ptr, ptr %"control value 11.163", align 1
  %293 = getelementptr i8, ptr %292, i32 4
  store ptr %293, ptr %"control value 11.164", align 1
  %294 = load ptr, ptr %"control value 11.157", align 1
  store ptr %294, ptr %"control value 11.165", align 1
  %295 = load ptr, ptr %"control value 11.165", align 1
  %296 = getelementptr i8, ptr %295, i32 4
  store ptr %296, ptr %"control value 11.166", align 1
  %297 = load ptr, ptr %"control value 11.166", align 1
  %298 = load i32, ptr %297, align 1
  store i32 %298, ptr %"control value 11.167", align 1
  %299 = load ptr, ptr %"control value 11.164", align 1
  %300 = load i32, ptr %"control value 11.167", align 1
  store i32 %300, ptr %299, align 1
  %301 = load ptr, ptr %"control value 11.156", align 1
  store ptr %301, ptr %"control value 11.168", align 1
  %302 = load ptr, ptr %"control value 11.168", align 1
  %303 = getelementptr i8, ptr %302, i32 8
  store ptr %303, ptr %"control value 11.169", align 1
  %304 = load ptr, ptr %"control value 11.157", align 1
  store ptr %304, ptr %"control value 11.170", align 1
  %305 = load ptr, ptr %"control value 11.170", align 1
  %306 = getelementptr i8, ptr %305, i32 8
  store ptr %306, ptr %"control value 11.171", align 1
  %307 = load ptr, ptr %"control value 11.171", align 1
  %308 = load i64, ptr %307, align 1
  store i64 %308, ptr %"control value 11.172", align 1
  %309 = load ptr, ptr %"control value 11.169", align 1
  %310 = load i64, ptr %"control value 11.172", align 1
  store i64 %310, ptr %309, align 1
  %311 = load ptr, ptr %"control value 11.156", align 1
  store ptr %311, ptr %"control value 11.173", align 1
  %312 = load ptr, ptr %"control value 11.173", align 1
  %313 = getelementptr i8, ptr %312, i32 16
  store ptr %313, ptr %"control value 11.174", align 1
  %314 = load ptr, ptr %"control value 11.157", align 1
  store ptr %314, ptr %"control value 11.175", align 1
  %315 = load ptr, ptr %"control value 11.175", align 1
  %316 = getelementptr i8, ptr %315, i32 16
  store ptr %316, ptr %"control value 11.176", align 1
  %317 = load ptr, ptr %"control value 11.176", align 1
  %318 = load i64, ptr %317, align 1
  store i64 %318, ptr %"control value 11.177", align 1
  %319 = load ptr, ptr %"control value 11.174", align 1
  %320 = load i64, ptr %"control value 11.177", align 1
  store i64 %320, ptr %319, align 1
  store ptr %"control value 11.155", ptr %"control value 11.178", align 1
  %321 = load ptr, ptr %"control value 11.178", align 1
  %322 = call i64 @tower.fn.float_nan(ptr %321)
  store i64 %322, ptr %"control value 11.179", align 1
  %323 = load i64, ptr %"control value 11.179", align 1
  ret i64 %323

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %324 = getelementptr i8, ptr %left, i32 4
  %325 = load i32, ptr %324, align 1
  store i32 %325, ptr %"control value 11.180", align 1
  %326 = load i32, ptr %"control value 11.180", align 1
  %327 = icmp eq i32 %326, 2
  %328 = zext i1 %327 to i8
  store i8 %328, ptr %"control value 11.181", align 1
  %329 = load i8, ptr %"control value 11.181", align 1
  store i8 %329, ptr %"control value 11.182", align 1
  %330 = load i8, ptr %"control value 11.181", align 1
  %331 = icmp ne i8 %330, 0
  br i1 %331, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  br label %if.end6

if.else5:                                         ; preds = %if.end3
  %332 = getelementptr i8, ptr %right, i32 4
  %333 = load i32, ptr %332, align 1
  store i32 %333, ptr %"control value 11.183", align 1
  %334 = load i32, ptr %"control value 11.183", align 1
  %335 = icmp eq i32 %334, 2
  %336 = zext i1 %335 to i8
  store i8 %336, ptr %"control value 11.184", align 1
  %337 = load i8, ptr %"control value 11.184", align 1
  store i8 %337, ptr %"control value 11.182", align 1
  br label %if.end6

if.end6:                                          ; preds = %if.else5, %if.body4
  %338 = load i8, ptr %"control value 11.182", align 1
  %339 = icmp ne i8 %338, 0
  br i1 %339, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %340 = getelementptr i8, ptr %left, i32 4
  %341 = load i32, ptr %340, align 1
  store i32 %341, ptr %"control value 11.185", align 1
  %342 = load i32, ptr %"control value 11.185", align 1
  %343 = icmp eq i32 %342, 0
  %344 = zext i1 %343 to i8
  store i8 %344, ptr %"control value 11.186", align 1
  %345 = load i8, ptr %"control value 11.186", align 1
  store i8 %345, ptr %"control value 11.187", align 1
  %346 = load i8, ptr %"control value 11.186", align 1
  %347 = icmp ne i8 %346, 0
  br i1 %347, label %if.body10, label %if.else11

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %348 = getelementptr i8, ptr %left, i32 4
  %349 = load i32, ptr %348, align 1
  store i32 %349, ptr %"control value 11.242", align 1
  %350 = load i32, ptr %"control value 11.242", align 1
  %351 = icmp eq i32 %350, 0
  %352 = zext i1 %351 to i8
  store i8 %352, ptr %"control value 11.243", align 1
  %353 = load i8, ptr %"control value 11.243", align 1
  store i8 %353, ptr %"control value 11.244", align 1
  %354 = load i8, ptr %"control value 11.243", align 1
  %355 = icmp ne i8 %354, 0
  br i1 %355, label %if.body16, label %if.else17

if.body10:                                        ; preds = %if.body7
  br label %if.end12

if.else11:                                        ; preds = %if.body7
  %356 = getelementptr i8, ptr %right, i32 4
  %357 = load i32, ptr %356, align 1
  store i32 %357, ptr %"control value 11.188", align 1
  %358 = load i32, ptr %"control value 11.188", align 1
  %359 = icmp eq i32 %358, 0
  %360 = zext i1 %359 to i8
  store i8 %360, ptr %"control value 11.189", align 1
  %361 = load i8, ptr %"control value 11.189", align 1
  store i8 %361, ptr %"control value 11.187", align 1
  br label %if.end12

if.end12:                                         ; preds = %if.else11, %if.body10
  %362 = load i8, ptr %"control value 11.187", align 1
  %363 = icmp ne i8 %362, 0
  br i1 %363, label %if.body13, label %if.else14

if.body13:                                        ; preds = %if.end12
  store ptr %"control value 11.190", ptr %"control value 11.191", align 1
  store ptr %layout, ptr %"control value 11.192", align 1
  %364 = load ptr, ptr %"control value 11.191", align 1
  store ptr %364, ptr %"control value 11.193", align 1
  %365 = load ptr, ptr %"control value 11.193", align 1
  %366 = getelementptr i8, ptr %365, i32 0
  store ptr %366, ptr %"control value 11.194", align 1
  %367 = load ptr, ptr %"control value 11.192", align 1
  store ptr %367, ptr %"control value 11.195", align 1
  %368 = load ptr, ptr %"control value 11.195", align 1
  %369 = getelementptr i8, ptr %368, i32 0
  store ptr %369, ptr %"control value 11.196", align 1
  %370 = load ptr, ptr %"control value 11.196", align 1
  %371 = load i32, ptr %370, align 1
  store i32 %371, ptr %"control value 11.197", align 1
  %372 = load ptr, ptr %"control value 11.194", align 1
  %373 = load i32, ptr %"control value 11.197", align 1
  store i32 %373, ptr %372, align 1
  %374 = load ptr, ptr %"control value 11.191", align 1
  store ptr %374, ptr %"control value 11.198", align 1
  %375 = load ptr, ptr %"control value 11.198", align 1
  %376 = getelementptr i8, ptr %375, i32 4
  store ptr %376, ptr %"control value 11.199", align 1
  %377 = load ptr, ptr %"control value 11.192", align 1
  store ptr %377, ptr %"control value 11.200", align 1
  %378 = load ptr, ptr %"control value 11.200", align 1
  %379 = getelementptr i8, ptr %378, i32 4
  store ptr %379, ptr %"control value 11.201", align 1
  %380 = load ptr, ptr %"control value 11.201", align 1
  %381 = load i32, ptr %380, align 1
  store i32 %381, ptr %"control value 11.202", align 1
  %382 = load ptr, ptr %"control value 11.199", align 1
  %383 = load i32, ptr %"control value 11.202", align 1
  store i32 %383, ptr %382, align 1
  %384 = load ptr, ptr %"control value 11.191", align 1
  store ptr %384, ptr %"control value 11.203", align 1
  %385 = load ptr, ptr %"control value 11.203", align 1
  %386 = getelementptr i8, ptr %385, i32 8
  store ptr %386, ptr %"control value 11.204", align 1
  %387 = load ptr, ptr %"control value 11.192", align 1
  store ptr %387, ptr %"control value 11.205", align 1
  %388 = load ptr, ptr %"control value 11.205", align 1
  %389 = getelementptr i8, ptr %388, i32 8
  store ptr %389, ptr %"control value 11.206", align 1
  %390 = load ptr, ptr %"control value 11.206", align 1
  %391 = load i64, ptr %390, align 1
  store i64 %391, ptr %"control value 11.207", align 1
  %392 = load ptr, ptr %"control value 11.204", align 1
  %393 = load i64, ptr %"control value 11.207", align 1
  store i64 %393, ptr %392, align 1
  %394 = load ptr, ptr %"control value 11.191", align 1
  store ptr %394, ptr %"control value 11.208", align 1
  %395 = load ptr, ptr %"control value 11.208", align 1
  %396 = getelementptr i8, ptr %395, i32 16
  store ptr %396, ptr %"control value 11.209", align 1
  %397 = load ptr, ptr %"control value 11.192", align 1
  store ptr %397, ptr %"control value 11.210", align 1
  %398 = load ptr, ptr %"control value 11.210", align 1
  %399 = getelementptr i8, ptr %398, i32 16
  store ptr %399, ptr %"control value 11.211", align 1
  %400 = load ptr, ptr %"control value 11.211", align 1
  %401 = load i64, ptr %400, align 1
  store i64 %401, ptr %"control value 11.212", align 1
  %402 = load ptr, ptr %"control value 11.209", align 1
  %403 = load i64, ptr %"control value 11.212", align 1
  store i64 %403, ptr %402, align 1
  store ptr %"control value 11.190", ptr %"control value 11.213", align 1
  %404 = load ptr, ptr %"control value 11.213", align 1
  %405 = call i64 @tower.fn.float_nan(ptr %404)
  store i64 %405, ptr %"control value 11.214", align 1
  %406 = load i64, ptr %"control value 11.214", align 1
  ret i64 %406

if.else14:                                        ; preds = %if.end12
  br label %if.end15

if.end15:                                         ; preds = %if.else14
  %407 = getelementptr i8, ptr %layout, i32 16
  %408 = load i64, ptr %407, align 1
  store i64 %408, ptr %"control value 11.215", align 1
  %409 = load i8, ptr %negative, align 1
  store i8 %409, ptr %"control value 11.216", align 1
  store ptr %"control value 11.217", ptr %"control value 11.218", align 1
  store ptr %layout, ptr %"control value 11.219", align 1
  %410 = load ptr, ptr %"control value 11.218", align 1
  store ptr %410, ptr %"control value 11.220", align 1
  %411 = load ptr, ptr %"control value 11.220", align 1
  %412 = getelementptr i8, ptr %411, i32 0
  store ptr %412, ptr %"control value 11.221", align 1
  %413 = load ptr, ptr %"control value 11.219", align 1
  store ptr %413, ptr %"control value 11.222", align 1
  %414 = load ptr, ptr %"control value 11.222", align 1
  %415 = getelementptr i8, ptr %414, i32 0
  store ptr %415, ptr %"control value 11.223", align 1
  %416 = load ptr, ptr %"control value 11.223", align 1
  %417 = load i32, ptr %416, align 1
  store i32 %417, ptr %"control value 11.224", align 1
  %418 = load ptr, ptr %"control value 11.221", align 1
  %419 = load i32, ptr %"control value 11.224", align 1
  store i32 %419, ptr %418, align 1
  %420 = load ptr, ptr %"control value 11.218", align 1
  store ptr %420, ptr %"control value 11.225", align 1
  %421 = load ptr, ptr %"control value 11.225", align 1
  %422 = getelementptr i8, ptr %421, i32 4
  store ptr %422, ptr %"control value 11.226", align 1
  %423 = load ptr, ptr %"control value 11.219", align 1
  store ptr %423, ptr %"control value 11.227", align 1
  %424 = load ptr, ptr %"control value 11.227", align 1
  %425 = getelementptr i8, ptr %424, i32 4
  store ptr %425, ptr %"control value 11.228", align 1
  %426 = load ptr, ptr %"control value 11.228", align 1
  %427 = load i32, ptr %426, align 1
  store i32 %427, ptr %"control value 11.229", align 1
  %428 = load ptr, ptr %"control value 11.226", align 1
  %429 = load i32, ptr %"control value 11.229", align 1
  store i32 %429, ptr %428, align 1
  %430 = load ptr, ptr %"control value 11.218", align 1
  store ptr %430, ptr %"control value 11.230", align 1
  %431 = load ptr, ptr %"control value 11.230", align 1
  %432 = getelementptr i8, ptr %431, i32 8
  store ptr %432, ptr %"control value 11.231", align 1
  %433 = load ptr, ptr %"control value 11.219", align 1
  store ptr %433, ptr %"control value 11.232", align 1
  %434 = load ptr, ptr %"control value 11.232", align 1
  %435 = getelementptr i8, ptr %434, i32 8
  store ptr %435, ptr %"control value 11.233", align 1
  %436 = load ptr, ptr %"control value 11.233", align 1
  %437 = load i64, ptr %436, align 1
  store i64 %437, ptr %"control value 11.234", align 1
  %438 = load ptr, ptr %"control value 11.231", align 1
  %439 = load i64, ptr %"control value 11.234", align 1
  store i64 %439, ptr %438, align 1
  %440 = load ptr, ptr %"control value 11.218", align 1
  store ptr %440, ptr %"control value 11.235", align 1
  %441 = load ptr, ptr %"control value 11.235", align 1
  %442 = getelementptr i8, ptr %441, i32 16
  store ptr %442, ptr %"control value 11.236", align 1
  %443 = load ptr, ptr %"control value 11.219", align 1
  store ptr %443, ptr %"control value 11.237", align 1
  %444 = load ptr, ptr %"control value 11.237", align 1
  %445 = getelementptr i8, ptr %444, i32 16
  store ptr %445, ptr %"control value 11.238", align 1
  %446 = load ptr, ptr %"control value 11.238", align 1
  %447 = load i64, ptr %446, align 1
  store i64 %447, ptr %"control value 11.239", align 1
  %448 = load ptr, ptr %"control value 11.236", align 1
  %449 = load i64, ptr %"control value 11.239", align 1
  store i64 %449, ptr %448, align 1
  store ptr %"control value 11.217", ptr %"control value 11.240", align 1
  %450 = load i64, ptr %"control value 11.215", align 1
  %451 = load i8, ptr %"control value 11.216", align 1
  %452 = load ptr, ptr %"control value 11.240", align 1
  %453 = call i64 @tower.fn.float_signed(i64 %450, i8 zeroext %451, ptr %452)
  store i64 %453, ptr %"control value 11.241", align 1
  %454 = load i64, ptr %"control value 11.241", align 1
  ret i64 %454

if.body16:                                        ; preds = %if.end9
  br label %if.end18

if.else17:                                        ; preds = %if.end9
  %455 = getelementptr i8, ptr %right, i32 4
  %456 = load i32, ptr %455, align 1
  store i32 %456, ptr %"control value 11.245", align 1
  %457 = load i32, ptr %"control value 11.245", align 1
  %458 = icmp eq i32 %457, 0
  %459 = zext i1 %458 to i8
  store i8 %459, ptr %"control value 11.246", align 1
  %460 = load i8, ptr %"control value 11.246", align 1
  store i8 %460, ptr %"control value 11.244", align 1
  br label %if.end18

if.end18:                                         ; preds = %if.else17, %if.body16
  %461 = load i8, ptr %"control value 11.244", align 1
  %462 = icmp ne i8 %461, 0
  br i1 %462, label %if.body19, label %if.else20

if.body19:                                        ; preds = %if.end18
  %463 = load i8, ptr %negative, align 1
  store i8 %463, ptr %"control value 11.247", align 1
  store ptr %"control value 11.248", ptr %"control value 11.249", align 1
  store ptr %layout, ptr %"control value 11.250", align 1
  %464 = load ptr, ptr %"control value 11.249", align 1
  store ptr %464, ptr %"control value 11.251", align 1
  %465 = load ptr, ptr %"control value 11.251", align 1
  %466 = getelementptr i8, ptr %465, i32 0
  store ptr %466, ptr %"control value 11.252", align 1
  %467 = load ptr, ptr %"control value 11.250", align 1
  store ptr %467, ptr %"control value 11.253", align 1
  %468 = load ptr, ptr %"control value 11.253", align 1
  %469 = getelementptr i8, ptr %468, i32 0
  store ptr %469, ptr %"control value 11.254", align 1
  %470 = load ptr, ptr %"control value 11.254", align 1
  %471 = load i32, ptr %470, align 1
  store i32 %471, ptr %"control value 11.255", align 1
  %472 = load ptr, ptr %"control value 11.252", align 1
  %473 = load i32, ptr %"control value 11.255", align 1
  store i32 %473, ptr %472, align 1
  %474 = load ptr, ptr %"control value 11.249", align 1
  store ptr %474, ptr %"control value 11.256", align 1
  %475 = load ptr, ptr %"control value 11.256", align 1
  %476 = getelementptr i8, ptr %475, i32 4
  store ptr %476, ptr %"control value 11.257", align 1
  %477 = load ptr, ptr %"control value 11.250", align 1
  store ptr %477, ptr %"control value 11.258", align 1
  %478 = load ptr, ptr %"control value 11.258", align 1
  %479 = getelementptr i8, ptr %478, i32 4
  store ptr %479, ptr %"control value 11.259", align 1
  %480 = load ptr, ptr %"control value 11.259", align 1
  %481 = load i32, ptr %480, align 1
  store i32 %481, ptr %"control value 11.260", align 1
  %482 = load ptr, ptr %"control value 11.257", align 1
  %483 = load i32, ptr %"control value 11.260", align 1
  store i32 %483, ptr %482, align 1
  %484 = load ptr, ptr %"control value 11.249", align 1
  store ptr %484, ptr %"control value 11.261", align 1
  %485 = load ptr, ptr %"control value 11.261", align 1
  %486 = getelementptr i8, ptr %485, i32 8
  store ptr %486, ptr %"control value 11.262", align 1
  %487 = load ptr, ptr %"control value 11.250", align 1
  store ptr %487, ptr %"control value 11.263", align 1
  %488 = load ptr, ptr %"control value 11.263", align 1
  %489 = getelementptr i8, ptr %488, i32 8
  store ptr %489, ptr %"control value 11.264", align 1
  %490 = load ptr, ptr %"control value 11.264", align 1
  %491 = load i64, ptr %490, align 1
  store i64 %491, ptr %"control value 11.265", align 1
  %492 = load ptr, ptr %"control value 11.262", align 1
  %493 = load i64, ptr %"control value 11.265", align 1
  store i64 %493, ptr %492, align 1
  %494 = load ptr, ptr %"control value 11.249", align 1
  store ptr %494, ptr %"control value 11.266", align 1
  %495 = load ptr, ptr %"control value 11.266", align 1
  %496 = getelementptr i8, ptr %495, i32 16
  store ptr %496, ptr %"control value 11.267", align 1
  %497 = load ptr, ptr %"control value 11.250", align 1
  store ptr %497, ptr %"control value 11.268", align 1
  %498 = load ptr, ptr %"control value 11.268", align 1
  %499 = getelementptr i8, ptr %498, i32 16
  store ptr %499, ptr %"control value 11.269", align 1
  %500 = load ptr, ptr %"control value 11.269", align 1
  %501 = load i64, ptr %500, align 1
  store i64 %501, ptr %"control value 11.270", align 1
  %502 = load ptr, ptr %"control value 11.267", align 1
  %503 = load i64, ptr %"control value 11.270", align 1
  store i64 %503, ptr %502, align 1
  store ptr %"control value 11.248", ptr %"control value 11.271", align 1
  %504 = load i8, ptr %"control value 11.247", align 1
  %505 = load ptr, ptr %"control value 11.271", align 1
  %506 = call i64 @tower.fn.float_signed(i64 0, i8 zeroext %504, ptr %505)
  store i64 %506, ptr %"control value 11.272", align 1
  %507 = load i64, ptr %"control value 11.272", align 1
  ret i64 %507

if.else20:                                        ; preds = %if.end18
  br label %if.end21

if.end21:                                         ; preds = %if.else20
  store ptr %product, ptr %"control value 11.273", align 1
  %508 = getelementptr i8, ptr %left, i32 8
  %509 = load i64, ptr %508, align 1
  store i64 %509, ptr %"control value 11.275", align 1
  %510 = getelementptr i8, ptr %right, i32 8
  %511 = load i64, ptr %510, align 1
  store i64 %511, ptr %"control value 11.276", align 1
  store ptr %"control value 11.274", ptr %"control value 11.277", align 1
  %512 = load i64, ptr %"control value 11.275", align 1
  %513 = load i64, ptr %"control value 11.276", align 1
  %514 = load ptr, ptr %"control value 11.277", align 1
  call void @tower.fn.float_product(i64 %512, i64 %513, ptr %514)
  %515 = load ptr, ptr %"control value 11.273", align 1
  store ptr %515, ptr %"control value 11.278", align 1
  store ptr %"control value 11.274", ptr %"control value 11.279", align 1
  %516 = load ptr, ptr %"control value 11.278", align 1
  store ptr %516, ptr %"control value 11.280", align 1
  %517 = load ptr, ptr %"control value 11.280", align 1
  %518 = getelementptr i8, ptr %517, i32 0
  store ptr %518, ptr %"control value 11.281", align 1
  %519 = load ptr, ptr %"control value 11.279", align 1
  store ptr %519, ptr %"control value 11.282", align 1
  %520 = load ptr, ptr %"control value 11.282", align 1
  %521 = getelementptr i8, ptr %520, i32 0
  store ptr %521, ptr %"control value 11.283", align 1
  %522 = load ptr, ptr %"control value 11.283", align 1
  %523 = load i64, ptr %522, align 1
  store i64 %523, ptr %"control value 11.284", align 1
  %524 = load ptr, ptr %"control value 11.281", align 1
  %525 = load i64, ptr %"control value 11.284", align 1
  store i64 %525, ptr %524, align 1
  %526 = load ptr, ptr %"control value 11.278", align 1
  store ptr %526, ptr %"control value 11.285", align 1
  %527 = load ptr, ptr %"control value 11.285", align 1
  %528 = getelementptr i8, ptr %527, i32 8
  store ptr %528, ptr %"control value 11.286", align 1
  %529 = load ptr, ptr %"control value 11.279", align 1
  store ptr %529, ptr %"control value 11.287", align 1
  %530 = load ptr, ptr %"control value 11.287", align 1
  %531 = getelementptr i8, ptr %530, i32 8
  store ptr %531, ptr %"control value 11.288", align 1
  %532 = load ptr, ptr %"control value 11.288", align 1
  %533 = load i64, ptr %532, align 1
  store i64 %533, ptr %"control value 11.289", align 1
  %534 = load ptr, ptr %"control value 11.286", align 1
  %535 = load i64, ptr %"control value 11.289", align 1
  store i64 %535, ptr %534, align 1
  %536 = getelementptr i8, ptr %layout, i32 0
  %537 = load i32, ptr %536, align 1
  store i32 %537, ptr %"control value 11.290", align 1
  store i32 3, ptr %"control value 11.291", align 1
  %538 = load i32, ptr %"control value 11.290", align 1
  %539 = load i32, ptr %"control value 11.291", align 1
  %540 = sub i32 %538, %539
  store i32 %540, ptr %"control value 11.292", align 1
  %541 = load i32, ptr %"control value 11.292", align 1
  store i32 %541, ptr %shift, align 1
  %542 = getelementptr i8, ptr %product, i32 8
  %543 = load i64, ptr %542, align 1
  store i64 %543, ptr %"control value 11.293", align 1
  store i32 64, ptr %"control value 11.294", align 1
  %544 = load i32, ptr %shift, align 1
  store i32 %544, ptr %"control value 11.295", align 1
  %545 = load i32, ptr %"control value 11.294", align 1
  %546 = load i32, ptr %"control value 11.295", align 1
  %547 = sub i32 %545, %546
  store i32 %547, ptr %"control value 11.296", align 1
  %548 = load i32, ptr %"control value 11.296", align 1
  %549 = and i32 %548, 63
  store i32 %549, ptr %"control value 11.297", align 1
  %550 = load i32, ptr %"control value 11.297", align 1
  store i32 %550, ptr %"control value 11.298", align 1
  %551 = load i64, ptr %"control value 11.293", align 1
  store i64 %551, ptr %"control value 11.299", align 1
  br label %loop

loop:                                             ; preds = %if.end24, %if.end21
  %552 = load i32, ptr %"control value 11.298", align 1
  %553 = icmp eq i32 %552, 0
  %554 = zext i1 %553 to i8
  store i8 %554, ptr %"control value 11.300", align 1
  %555 = load i8, ptr %"control value 11.300", align 1
  %556 = icmp ne i8 %555, 0
  br i1 %556, label %if.body22, label %if.else23

loop.end:                                         ; preds = %if.body22
  %557 = getelementptr i8, ptr %product, i32 0
  %558 = load i64, ptr %557, align 1
  store i64 %558, ptr %"control value 11.303", align 1
  %559 = load i32, ptr %shift, align 1
  store i32 %559, ptr %"control value 11.304", align 1
  %560 = load i64, ptr %"control value 11.303", align 1
  %561 = load i32, ptr %"control value 11.304", align 1
  %562 = call i64 @tower.fn.float_shift_jam(i64 %560, i32 %561)
  store i64 %562, ptr %"control value 11.305", align 1
  %563 = load i64, ptr %"control value 11.299", align 1
  %564 = load i64, ptr %"control value 11.305", align 1
  %565 = or i64 %563, %564
  store i64 %565, ptr %"control value 11.306", align 1
  %566 = load i64, ptr %"control value 11.306", align 1
  store i64 %566, ptr %extended, align 1
  %567 = load i8, ptr %negative, align 1
  store i8 %567, ptr %"control value 11.307", align 1
  %568 = getelementptr i8, ptr %left, i32 16
  %569 = load i32, ptr %568, align 1
  store i32 %569, ptr %"control value 11.308", align 1
  %570 = getelementptr i8, ptr %right, i32 16
  %571 = load i32, ptr %570, align 1
  store i32 %571, ptr %"control value 11.309", align 1
  %572 = load i32, ptr %"control value 11.308", align 1
  %573 = load i32, ptr %"control value 11.309", align 1
  %574 = add i32 %572, %573
  store i32 %574, ptr %"control value 11.310", align 1
  %575 = load i64, ptr %extended, align 1
  store i64 %575, ptr %"control value 11.311", align 1
  store ptr %"control value 11.312", ptr %"control value 11.313", align 1
  store ptr %layout, ptr %"control value 11.314", align 1
  %576 = load ptr, ptr %"control value 11.313", align 1
  store ptr %576, ptr %"control value 11.315", align 1
  %577 = load ptr, ptr %"control value 11.315", align 1
  %578 = getelementptr i8, ptr %577, i32 0
  store ptr %578, ptr %"control value 11.316", align 1
  %579 = load ptr, ptr %"control value 11.314", align 1
  store ptr %579, ptr %"control value 11.317", align 1
  %580 = load ptr, ptr %"control value 11.317", align 1
  %581 = getelementptr i8, ptr %580, i32 0
  store ptr %581, ptr %"control value 11.318", align 1
  %582 = load ptr, ptr %"control value 11.318", align 1
  %583 = load i32, ptr %582, align 1
  store i32 %583, ptr %"control value 11.319", align 1
  %584 = load ptr, ptr %"control value 11.316", align 1
  %585 = load i32, ptr %"control value 11.319", align 1
  store i32 %585, ptr %584, align 1
  %586 = load ptr, ptr %"control value 11.313", align 1
  store ptr %586, ptr %"control value 11.320", align 1
  %587 = load ptr, ptr %"control value 11.320", align 1
  %588 = getelementptr i8, ptr %587, i32 4
  store ptr %588, ptr %"control value 11.321", align 1
  %589 = load ptr, ptr %"control value 11.314", align 1
  store ptr %589, ptr %"control value 11.322", align 1
  %590 = load ptr, ptr %"control value 11.322", align 1
  %591 = getelementptr i8, ptr %590, i32 4
  store ptr %591, ptr %"control value 11.323", align 1
  %592 = load ptr, ptr %"control value 11.323", align 1
  %593 = load i32, ptr %592, align 1
  store i32 %593, ptr %"control value 11.324", align 1
  %594 = load ptr, ptr %"control value 11.321", align 1
  %595 = load i32, ptr %"control value 11.324", align 1
  store i32 %595, ptr %594, align 1
  %596 = load ptr, ptr %"control value 11.313", align 1
  store ptr %596, ptr %"control value 11.325", align 1
  %597 = load ptr, ptr %"control value 11.325", align 1
  %598 = getelementptr i8, ptr %597, i32 8
  store ptr %598, ptr %"control value 11.326", align 1
  %599 = load ptr, ptr %"control value 11.314", align 1
  store ptr %599, ptr %"control value 11.327", align 1
  %600 = load ptr, ptr %"control value 11.327", align 1
  %601 = getelementptr i8, ptr %600, i32 8
  store ptr %601, ptr %"control value 11.328", align 1
  %602 = load ptr, ptr %"control value 11.328", align 1
  %603 = load i64, ptr %602, align 1
  store i64 %603, ptr %"control value 11.329", align 1
  %604 = load ptr, ptr %"control value 11.326", align 1
  %605 = load i64, ptr %"control value 11.329", align 1
  store i64 %605, ptr %604, align 1
  %606 = load ptr, ptr %"control value 11.313", align 1
  store ptr %606, ptr %"control value 11.330", align 1
  %607 = load ptr, ptr %"control value 11.330", align 1
  %608 = getelementptr i8, ptr %607, i32 16
  store ptr %608, ptr %"control value 11.331", align 1
  %609 = load ptr, ptr %"control value 11.314", align 1
  store ptr %609, ptr %"control value 11.332", align 1
  %610 = load ptr, ptr %"control value 11.332", align 1
  %611 = getelementptr i8, ptr %610, i32 16
  store ptr %611, ptr %"control value 11.333", align 1
  %612 = load ptr, ptr %"control value 11.333", align 1
  %613 = load i64, ptr %612, align 1
  store i64 %613, ptr %"control value 11.334", align 1
  %614 = load ptr, ptr %"control value 11.331", align 1
  %615 = load i64, ptr %"control value 11.334", align 1
  store i64 %615, ptr %614, align 1
  store ptr %"control value 11.312", ptr %"control value 11.335", align 1
  %616 = load i8, ptr %"control value 11.307", align 1
  %617 = load i32, ptr %"control value 11.310", align 1
  %618 = load i64, ptr %"control value 11.311", align 1
  %619 = load ptr, ptr %"control value 11.335", align 1
  %620 = call i64 @tower.fn.float_pack(i8 zeroext %616, i32 %617, i64 %618, ptr %619)
  store i64 %620, ptr %"control value 11.336", align 1
  %621 = load i64, ptr %"control value 11.336", align 1
  ret i64 %621

if.body22:                                        ; preds = %loop
  br label %loop.end

if.else23:                                        ; preds = %loop
  br label %if.end24

if.end24:                                         ; preds = %if.else23
  %622 = load i64, ptr %"control value 11.299", align 1
  %623 = mul i64 %622, 2
  store i64 %623, ptr %"control value 11.301", align 1
  %624 = load i64, ptr %"control value 11.301", align 1
  store i64 %624, ptr %"control value 11.299", align 1
  %625 = load i32, ptr %"control value 11.298", align 1
  %626 = sub i32 %625, 1
  store i32 %626, ptr %"control value 11.302", align 1
  %627 = load i32, ptr %"control value 11.302", align 1
  store i32 %627, ptr %"control value 11.298", align 1
  br label %loop
}

define internal i64 @tower.fn.float_divide_bits(i64 %0, i64 %1, ptr %2) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %left = alloca [24 x i8], align 8
  %right = alloca [24 x i8], align 8
  %negative = alloca i8, align 1
  %exponent = alloca i32, align 4
  %remainder = alloca i64, align 8
  %quotient = alloca i64, align 8
  %bit = alloca i32, align 4
  %"control check 12.0" = alloca i8, align 1
  %"aggregate value 12.0" = alloca ptr, align 4
  %"control value 12.0" = alloca ptr, align 4
  %"control value 12.1" = alloca [24 x i8], align 8
  %"control value 12.2" = alloca ptr, align 4
  %"control value 12.3" = alloca ptr, align 4
  %"control value 12.4" = alloca ptr, align 4
  %"control value 12.5" = alloca ptr, align 4
  %"control value 12.6" = alloca ptr, align 4
  %"control value 12.7" = alloca ptr, align 4
  %"control value 12.8" = alloca ptr, align 4
  %"control value 12.9" = alloca i32, align 4
  %"control value 12.10" = alloca ptr, align 4
  %"control value 12.11" = alloca ptr, align 4
  %"control value 12.12" = alloca ptr, align 4
  %"control value 12.13" = alloca ptr, align 4
  %"control value 12.14" = alloca i32, align 4
  %"control value 12.15" = alloca ptr, align 4
  %"control value 12.16" = alloca ptr, align 4
  %"control value 12.17" = alloca ptr, align 4
  %"control value 12.18" = alloca ptr, align 4
  %"control value 12.19" = alloca i64, align 8
  %"control value 12.20" = alloca ptr, align 4
  %"control value 12.21" = alloca ptr, align 4
  %"control value 12.22" = alloca ptr, align 4
  %"control value 12.23" = alloca ptr, align 4
  %"control value 12.24" = alloca i64, align 8
  %"control value 12.25" = alloca ptr, align 4
  %"control value 12.26" = alloca ptr, align 4
  %"control value 12.27" = alloca ptr, align 4
  %"control value 12.28" = alloca ptr, align 4
  %"control value 12.29" = alloca ptr, align 4
  %"control value 12.30" = alloca ptr, align 4
  %"control value 12.31" = alloca i32, align 4
  %"control value 12.32" = alloca ptr, align 4
  %"control value 12.33" = alloca ptr, align 4
  %"control value 12.34" = alloca ptr, align 4
  %"control value 12.35" = alloca ptr, align 4
  %"control value 12.36" = alloca i32, align 4
  %"control value 12.37" = alloca ptr, align 4
  %"control value 12.38" = alloca ptr, align 4
  %"control value 12.39" = alloca ptr, align 4
  %"control value 12.40" = alloca ptr, align 4
  %"control value 12.41" = alloca i64, align 8
  %"control value 12.42" = alloca ptr, align 4
  %"control value 12.43" = alloca ptr, align 4
  %"control value 12.44" = alloca ptr, align 4
  %"control value 12.45" = alloca ptr, align 4
  %"control value 12.46" = alloca i64, align 8
  %"control value 12.47" = alloca ptr, align 4
  %"control value 12.48" = alloca [24 x i8], align 8
  %"control value 12.49" = alloca i64, align 8
  %"control value 12.50" = alloca [24 x i8], align 8
  %"control value 12.51" = alloca ptr, align 4
  %"control value 12.52" = alloca ptr, align 4
  %"control value 12.53" = alloca ptr, align 4
  %"control value 12.54" = alloca ptr, align 4
  %"control value 12.55" = alloca ptr, align 4
  %"control value 12.56" = alloca ptr, align 4
  %"control value 12.57" = alloca i32, align 4
  %"control value 12.58" = alloca ptr, align 4
  %"control value 12.59" = alloca ptr, align 4
  %"control value 12.60" = alloca ptr, align 4
  %"control value 12.61" = alloca ptr, align 4
  %"control value 12.62" = alloca i32, align 4
  %"control value 12.63" = alloca ptr, align 4
  %"control value 12.64" = alloca ptr, align 4
  %"control value 12.65" = alloca ptr, align 4
  %"control value 12.66" = alloca ptr, align 4
  %"control value 12.67" = alloca i64, align 8
  %"control value 12.68" = alloca ptr, align 4
  %"control value 12.69" = alloca ptr, align 4
  %"control value 12.70" = alloca ptr, align 4
  %"control value 12.71" = alloca ptr, align 4
  %"control value 12.72" = alloca i64, align 8
  %"control value 12.73" = alloca ptr, align 4
  %"control value 12.74" = alloca ptr, align 4
  %"control value 12.75" = alloca ptr, align 4
  %"control value 12.76" = alloca ptr, align 4
  %"control value 12.77" = alloca ptr, align 4
  %"control value 12.78" = alloca ptr, align 4
  %"control value 12.79" = alloca ptr, align 4
  %"control value 12.80" = alloca ptr, align 4
  %"control value 12.81" = alloca i8, align 1
  %"control value 12.82" = alloca ptr, align 4
  %"control value 12.83" = alloca ptr, align 4
  %"control value 12.84" = alloca ptr, align 4
  %"control value 12.85" = alloca ptr, align 4
  %"control value 12.86" = alloca i32, align 4
  %"control value 12.87" = alloca ptr, align 4
  %"control value 12.88" = alloca ptr, align 4
  %"control value 12.89" = alloca ptr, align 4
  %"control value 12.90" = alloca ptr, align 4
  %"control value 12.91" = alloca i64, align 8
  %"control value 12.92" = alloca ptr, align 4
  %"control value 12.93" = alloca ptr, align 4
  %"control value 12.94" = alloca ptr, align 4
  %"control value 12.95" = alloca ptr, align 4
  %"control value 12.96" = alloca i32, align 4
  %"control value 12.97" = alloca ptr, align 4
  %"control value 12.98" = alloca [24 x i8], align 8
  %"control value 12.99" = alloca i64, align 8
  %"control value 12.100" = alloca [24 x i8], align 8
  %"control value 12.101" = alloca ptr, align 4
  %"control value 12.102" = alloca ptr, align 4
  %"control value 12.103" = alloca ptr, align 4
  %"control value 12.104" = alloca ptr, align 4
  %"control value 12.105" = alloca ptr, align 4
  %"control value 12.106" = alloca ptr, align 4
  %"control value 12.107" = alloca i32, align 4
  %"control value 12.108" = alloca ptr, align 4
  %"control value 12.109" = alloca ptr, align 4
  %"control value 12.110" = alloca ptr, align 4
  %"control value 12.111" = alloca ptr, align 4
  %"control value 12.112" = alloca i32, align 4
  %"control value 12.113" = alloca ptr, align 4
  %"control value 12.114" = alloca ptr, align 4
  %"control value 12.115" = alloca ptr, align 4
  %"control value 12.116" = alloca ptr, align 4
  %"control value 12.117" = alloca i64, align 8
  %"control value 12.118" = alloca ptr, align 4
  %"control value 12.119" = alloca ptr, align 4
  %"control value 12.120" = alloca ptr, align 4
  %"control value 12.121" = alloca ptr, align 4
  %"control value 12.122" = alloca i64, align 8
  %"control value 12.123" = alloca ptr, align 4
  %"control value 12.124" = alloca ptr, align 4
  %"control value 12.125" = alloca ptr, align 4
  %"control value 12.126" = alloca ptr, align 4
  %"control value 12.127" = alloca ptr, align 4
  %"control value 12.128" = alloca ptr, align 4
  %"control value 12.129" = alloca ptr, align 4
  %"control value 12.130" = alloca ptr, align 4
  %"control value 12.131" = alloca i8, align 1
  %"control value 12.132" = alloca ptr, align 4
  %"control value 12.133" = alloca ptr, align 4
  %"control value 12.134" = alloca ptr, align 4
  %"control value 12.135" = alloca ptr, align 4
  %"control value 12.136" = alloca i32, align 4
  %"control value 12.137" = alloca ptr, align 4
  %"control value 12.138" = alloca ptr, align 4
  %"control value 12.139" = alloca ptr, align 4
  %"control value 12.140" = alloca ptr, align 4
  %"control value 12.141" = alloca i64, align 8
  %"control value 12.142" = alloca ptr, align 4
  %"control value 12.143" = alloca ptr, align 4
  %"control value 12.144" = alloca ptr, align 4
  %"control value 12.145" = alloca ptr, align 4
  %"control value 12.146" = alloca i32, align 4
  %"control value 12.147" = alloca i8, align 1
  %"control value 12.148" = alloca i8, align 1
  %"control value 12.149" = alloca i8, align 1
  %"control value 12.150" = alloca i32, align 4
  %"control value 12.151" = alloca i8, align 1
  %"control value 12.152" = alloca i8, align 1
  %"control value 12.153" = alloca i32, align 4
  %"control value 12.154" = alloca i8, align 1
  %"control value 12.155" = alloca [24 x i8], align 8
  %"control value 12.156" = alloca ptr, align 4
  %"control value 12.157" = alloca ptr, align 4
  %"control value 12.158" = alloca ptr, align 4
  %"control value 12.159" = alloca ptr, align 4
  %"control value 12.160" = alloca ptr, align 4
  %"control value 12.161" = alloca ptr, align 4
  %"control value 12.162" = alloca i32, align 4
  %"control value 12.163" = alloca ptr, align 4
  %"control value 12.164" = alloca ptr, align 4
  %"control value 12.165" = alloca ptr, align 4
  %"control value 12.166" = alloca ptr, align 4
  %"control value 12.167" = alloca i32, align 4
  %"control value 12.168" = alloca ptr, align 4
  %"control value 12.169" = alloca ptr, align 4
  %"control value 12.170" = alloca ptr, align 4
  %"control value 12.171" = alloca ptr, align 4
  %"control value 12.172" = alloca i64, align 8
  %"control value 12.173" = alloca ptr, align 4
  %"control value 12.174" = alloca ptr, align 4
  %"control value 12.175" = alloca ptr, align 4
  %"control value 12.176" = alloca ptr, align 4
  %"control value 12.177" = alloca i64, align 8
  %"control value 12.178" = alloca ptr, align 4
  %"control value 12.179" = alloca i64, align 8
  %"control value 12.180" = alloca i32, align 4
  %"control value 12.181" = alloca i8, align 1
  %"control value 12.182" = alloca i8, align 1
  %"control value 12.183" = alloca i32, align 4
  %"control value 12.184" = alloca i8, align 1
  %"control value 12.185" = alloca i8, align 1
  %"control value 12.186" = alloca i32, align 4
  %"control value 12.187" = alloca i8, align 1
  %"control value 12.188" = alloca i8, align 1
  %"control value 12.189" = alloca i32, align 4
  %"control value 12.190" = alloca i8, align 1
  %"control value 12.191" = alloca [24 x i8], align 8
  %"control value 12.192" = alloca ptr, align 4
  %"control value 12.193" = alloca ptr, align 4
  %"control value 12.194" = alloca ptr, align 4
  %"control value 12.195" = alloca ptr, align 4
  %"control value 12.196" = alloca ptr, align 4
  %"control value 12.197" = alloca ptr, align 4
  %"control value 12.198" = alloca i32, align 4
  %"control value 12.199" = alloca ptr, align 4
  %"control value 12.200" = alloca ptr, align 4
  %"control value 12.201" = alloca ptr, align 4
  %"control value 12.202" = alloca ptr, align 4
  %"control value 12.203" = alloca i32, align 4
  %"control value 12.204" = alloca ptr, align 4
  %"control value 12.205" = alloca ptr, align 4
  %"control value 12.206" = alloca ptr, align 4
  %"control value 12.207" = alloca ptr, align 4
  %"control value 12.208" = alloca i64, align 8
  %"control value 12.209" = alloca ptr, align 4
  %"control value 12.210" = alloca ptr, align 4
  %"control value 12.211" = alloca ptr, align 4
  %"control value 12.212" = alloca ptr, align 4
  %"control value 12.213" = alloca i64, align 8
  %"control value 12.214" = alloca ptr, align 4
  %"control value 12.215" = alloca i64, align 8
  %"control value 12.216" = alloca i32, align 4
  %"control value 12.217" = alloca i8, align 1
  %"control value 12.218" = alloca i8, align 1
  %"control value 12.219" = alloca i32, align 4
  %"control value 12.220" = alloca i8, align 1
  %"control value 12.221" = alloca i64, align 8
  %"control value 12.222" = alloca i8, align 1
  %"control value 12.223" = alloca [24 x i8], align 8
  %"control value 12.224" = alloca ptr, align 4
  %"control value 12.225" = alloca ptr, align 4
  %"control value 12.226" = alloca ptr, align 4
  %"control value 12.227" = alloca ptr, align 4
  %"control value 12.228" = alloca ptr, align 4
  %"control value 12.229" = alloca ptr, align 4
  %"control value 12.230" = alloca i32, align 4
  %"control value 12.231" = alloca ptr, align 4
  %"control value 12.232" = alloca ptr, align 4
  %"control value 12.233" = alloca ptr, align 4
  %"control value 12.234" = alloca ptr, align 4
  %"control value 12.235" = alloca i32, align 4
  %"control value 12.236" = alloca ptr, align 4
  %"control value 12.237" = alloca ptr, align 4
  %"control value 12.238" = alloca ptr, align 4
  %"control value 12.239" = alloca ptr, align 4
  %"control value 12.240" = alloca i64, align 8
  %"control value 12.241" = alloca ptr, align 4
  %"control value 12.242" = alloca ptr, align 4
  %"control value 12.243" = alloca ptr, align 4
  %"control value 12.244" = alloca ptr, align 4
  %"control value 12.245" = alloca i64, align 8
  %"control value 12.246" = alloca ptr, align 4
  %"control value 12.247" = alloca i64, align 8
  %"control value 12.248" = alloca i32, align 4
  %"control value 12.249" = alloca i8, align 1
  %"control value 12.250" = alloca i8, align 1
  %"control value 12.251" = alloca i32, align 4
  %"control value 12.252" = alloca i8, align 1
  %"control value 12.253" = alloca i8, align 1
  %"control value 12.254" = alloca [24 x i8], align 8
  %"control value 12.255" = alloca ptr, align 4
  %"control value 12.256" = alloca ptr, align 4
  %"control value 12.257" = alloca ptr, align 4
  %"control value 12.258" = alloca ptr, align 4
  %"control value 12.259" = alloca ptr, align 4
  %"control value 12.260" = alloca ptr, align 4
  %"control value 12.261" = alloca i32, align 4
  %"control value 12.262" = alloca ptr, align 4
  %"control value 12.263" = alloca ptr, align 4
  %"control value 12.264" = alloca ptr, align 4
  %"control value 12.265" = alloca ptr, align 4
  %"control value 12.266" = alloca i32, align 4
  %"control value 12.267" = alloca ptr, align 4
  %"control value 12.268" = alloca ptr, align 4
  %"control value 12.269" = alloca ptr, align 4
  %"control value 12.270" = alloca ptr, align 4
  %"control value 12.271" = alloca i64, align 8
  %"control value 12.272" = alloca ptr, align 4
  %"control value 12.273" = alloca ptr, align 4
  %"control value 12.274" = alloca ptr, align 4
  %"control value 12.275" = alloca ptr, align 4
  %"control value 12.276" = alloca i64, align 8
  %"control value 12.277" = alloca ptr, align 4
  %"control value 12.278" = alloca i64, align 8
  %"control value 12.279" = alloca i32, align 4
  %"control value 12.280" = alloca i32, align 4
  %"control value 12.281" = alloca i32, align 4
  %"control value 12.282" = alloca i64, align 8
  %"control value 12.283" = alloca i64, align 8
  %"control value 12.284" = alloca i64, align 8
  %"control value 12.285" = alloca i8, align 1
  %"control value 12.286" = alloca ptr, align 4
  %"control value 12.287" = alloca i64, align 8
  %"control value 12.288" = alloca i32, align 4
  %"control value 12.289" = alloca i32, align 4
  %"control value 12.290" = alloca i64, align 8
  %"control value 12.291" = alloca i8, align 1
  %"control value 12.292" = alloca i64, align 8
  %"control value 12.293" = alloca i32, align 4
  %"control value 12.294" = alloca ptr, align 4
  %"control value 12.295" = alloca i32, align 4
  %"control value 12.296" = alloca i32, align 4
  %"control value 12.297" = alloca ptr, align 4
  %"control value 12.298" = alloca i64, align 8
  %"control value 12.299" = alloca i64, align 8
  %"control value 12.300" = alloca i64, align 8
  %"control value 12.301" = alloca i32, align 4
  %"control value 12.302" = alloca i32, align 4
  %"control value 12.303" = alloca i32, align 4
  %"control value 12.304" = alloca i32, align 4
  %"control value 12.305" = alloca i8, align 1
  %"control value 12.306" = alloca i8, align 1
  %"control value 12.307" = alloca ptr, align 4
  %"control value 12.308" = alloca i64, align 8
  %"control value 12.309" = alloca i32, align 4
  %"control value 12.310" = alloca i32, align 4
  %"control value 12.311" = alloca i64, align 8
  %"control value 12.312" = alloca i8, align 1
  %"control value 12.313" = alloca i64, align 8
  %"control value 12.314" = alloca i32, align 4
  %"control value 12.315" = alloca ptr, align 4
  %"control value 12.316" = alloca i64, align 8
  %"control value 12.317" = alloca i32, align 4
  %"control value 12.318" = alloca i32, align 4
  %"control value 12.319" = alloca i64, align 8
  %"control value 12.320" = alloca i8, align 1
  %"control value 12.321" = alloca i64, align 8
  %"control value 12.322" = alloca i32, align 4
  %"control value 12.323" = alloca i64, align 8
  %"control value 12.324" = alloca i64, align 8
  %"control value 12.325" = alloca i8, align 1
  %"control value 12.326" = alloca ptr, align 4
  %"control value 12.327" = alloca i64, align 8
  %"control value 12.328" = alloca i64, align 8
  %"control value 12.329" = alloca i64, align 8
  %"control value 12.330" = alloca ptr, align 4
  %"control value 12.331" = alloca i64, align 8
  %"control value 12.332" = alloca i64, align 8
  %"control value 12.333" = alloca ptr, align 4
  %"control value 12.334" = alloca i32, align 4
  %"control value 12.335" = alloca i32, align 4
  %"control value 12.336" = alloca ptr, align 4
  %"control value 12.337" = alloca i64, align 8
  %"control value 12.338" = alloca i64, align 8
  %"control value 12.339" = alloca i8, align 1
  %"control value 12.340" = alloca i64, align 8
  %"control value 12.341" = alloca i64, align 8
  %"control value 12.342" = alloca i8, align 1
  %"control value 12.343" = alloca i32, align 4
  %"control value 12.344" = alloca i64, align 8
  %"control value 12.345" = alloca [24 x i8], align 8
  %"control value 12.346" = alloca ptr, align 4
  %"control value 12.347" = alloca ptr, align 4
  %"control value 12.348" = alloca ptr, align 4
  %"control value 12.349" = alloca ptr, align 4
  %"control value 12.350" = alloca ptr, align 4
  %"control value 12.351" = alloca ptr, align 4
  %"control value 12.352" = alloca i32, align 4
  %"control value 12.353" = alloca ptr, align 4
  %"control value 12.354" = alloca ptr, align 4
  %"control value 12.355" = alloca ptr, align 4
  %"control value 12.356" = alloca ptr, align 4
  %"control value 12.357" = alloca i32, align 4
  %"control value 12.358" = alloca ptr, align 4
  %"control value 12.359" = alloca ptr, align 4
  %"control value 12.360" = alloca ptr, align 4
  %"control value 12.361" = alloca ptr, align 4
  %"control value 12.362" = alloca i64, align 8
  %"control value 12.363" = alloca ptr, align 4
  %"control value 12.364" = alloca ptr, align 4
  %"control value 12.365" = alloca ptr, align 4
  %"control value 12.366" = alloca ptr, align 4
  %"control value 12.367" = alloca i64, align 8
  %"control value 12.368" = alloca ptr, align 4
  %"control value 12.369" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store ptr %2, ptr %"aggregate value 12.0", align 1
  store ptr %layout, ptr %"control value 12.0", align 1
  %3 = load ptr, ptr %"aggregate value 12.0", align 1
  store ptr %3, ptr %"control value 12.2", align 1
  store ptr %"control value 12.1", ptr %"control value 12.3", align 1
  %4 = load ptr, ptr %"control value 12.2", align 1
  store ptr %4, ptr %"control value 12.4", align 1
  %5 = load ptr, ptr %"control value 12.3", align 1
  store ptr %5, ptr %"control value 12.5", align 1
  %6 = load ptr, ptr %"control value 12.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 12.6", align 1
  %8 = load ptr, ptr %"control value 12.4", align 1
  store ptr %8, ptr %"control value 12.7", align 1
  %9 = load ptr, ptr %"control value 12.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 12.8", align 1
  %11 = load ptr, ptr %"control value 12.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 12.9", align 1
  %13 = load ptr, ptr %"control value 12.6", align 1
  %14 = load i32, ptr %"control value 12.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 12.3", align 1
  store ptr %15, ptr %"control value 12.10", align 1
  %16 = load ptr, ptr %"control value 12.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 12.11", align 1
  %18 = load ptr, ptr %"control value 12.4", align 1
  store ptr %18, ptr %"control value 12.12", align 1
  %19 = load ptr, ptr %"control value 12.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 12.13", align 1
  %21 = load ptr, ptr %"control value 12.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 12.14", align 1
  %23 = load ptr, ptr %"control value 12.11", align 1
  %24 = load i32, ptr %"control value 12.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 12.3", align 1
  store ptr %25, ptr %"control value 12.15", align 1
  %26 = load ptr, ptr %"control value 12.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 12.16", align 1
  %28 = load ptr, ptr %"control value 12.4", align 1
  store ptr %28, ptr %"control value 12.17", align 1
  %29 = load ptr, ptr %"control value 12.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 12.18", align 1
  %31 = load ptr, ptr %"control value 12.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 12.19", align 1
  %33 = load ptr, ptr %"control value 12.16", align 1
  %34 = load i64, ptr %"control value 12.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 12.3", align 1
  store ptr %35, ptr %"control value 12.20", align 1
  %36 = load ptr, ptr %"control value 12.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 12.21", align 1
  %38 = load ptr, ptr %"control value 12.4", align 1
  store ptr %38, ptr %"control value 12.22", align 1
  %39 = load ptr, ptr %"control value 12.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 12.23", align 1
  %41 = load ptr, ptr %"control value 12.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 12.24", align 1
  %43 = load ptr, ptr %"control value 12.21", align 1
  %44 = load i64, ptr %"control value 12.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 12.0", align 1
  store ptr %45, ptr %"control value 12.25", align 1
  store ptr %"control value 12.1", ptr %"control value 12.26", align 1
  %46 = load ptr, ptr %"control value 12.25", align 1
  store ptr %46, ptr %"control value 12.27", align 1
  %47 = load ptr, ptr %"control value 12.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 12.28", align 1
  %49 = load ptr, ptr %"control value 12.26", align 1
  store ptr %49, ptr %"control value 12.29", align 1
  %50 = load ptr, ptr %"control value 12.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 12.30", align 1
  %52 = load ptr, ptr %"control value 12.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 12.31", align 1
  %54 = load ptr, ptr %"control value 12.28", align 1
  %55 = load i32, ptr %"control value 12.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 12.25", align 1
  store ptr %56, ptr %"control value 12.32", align 1
  %57 = load ptr, ptr %"control value 12.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 12.33", align 1
  %59 = load ptr, ptr %"control value 12.26", align 1
  store ptr %59, ptr %"control value 12.34", align 1
  %60 = load ptr, ptr %"control value 12.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 12.35", align 1
  %62 = load ptr, ptr %"control value 12.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 12.36", align 1
  %64 = load ptr, ptr %"control value 12.33", align 1
  %65 = load i32, ptr %"control value 12.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 12.25", align 1
  store ptr %66, ptr %"control value 12.37", align 1
  %67 = load ptr, ptr %"control value 12.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 12.38", align 1
  %69 = load ptr, ptr %"control value 12.26", align 1
  store ptr %69, ptr %"control value 12.39", align 1
  %70 = load ptr, ptr %"control value 12.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 12.40", align 1
  %72 = load ptr, ptr %"control value 12.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 12.41", align 1
  %74 = load ptr, ptr %"control value 12.38", align 1
  %75 = load i64, ptr %"control value 12.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 12.25", align 1
  store ptr %76, ptr %"control value 12.42", align 1
  %77 = load ptr, ptr %"control value 12.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 12.43", align 1
  %79 = load ptr, ptr %"control value 12.26", align 1
  store ptr %79, ptr %"control value 12.44", align 1
  %80 = load ptr, ptr %"control value 12.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 12.45", align 1
  %82 = load ptr, ptr %"control value 12.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 12.46", align 1
  %84 = load ptr, ptr %"control value 12.43", align 1
  %85 = load i64, ptr %"control value 12.46", align 1
  store i64 %85, ptr %84, align 1
  store ptr %left, ptr %"control value 12.47", align 1
  %86 = load i64, ptr %a, align 1
  store i64 %86, ptr %"control value 12.49", align 1
  store ptr %"control value 12.50", ptr %"control value 12.51", align 1
  store ptr %layout, ptr %"control value 12.52", align 1
  %87 = load ptr, ptr %"control value 12.51", align 1
  store ptr %87, ptr %"control value 12.53", align 1
  %88 = load ptr, ptr %"control value 12.53", align 1
  %89 = getelementptr i8, ptr %88, i32 0
  store ptr %89, ptr %"control value 12.54", align 1
  %90 = load ptr, ptr %"control value 12.52", align 1
  store ptr %90, ptr %"control value 12.55", align 1
  %91 = load ptr, ptr %"control value 12.55", align 1
  %92 = getelementptr i8, ptr %91, i32 0
  store ptr %92, ptr %"control value 12.56", align 1
  %93 = load ptr, ptr %"control value 12.56", align 1
  %94 = load i32, ptr %93, align 1
  store i32 %94, ptr %"control value 12.57", align 1
  %95 = load ptr, ptr %"control value 12.54", align 1
  %96 = load i32, ptr %"control value 12.57", align 1
  store i32 %96, ptr %95, align 1
  %97 = load ptr, ptr %"control value 12.51", align 1
  store ptr %97, ptr %"control value 12.58", align 1
  %98 = load ptr, ptr %"control value 12.58", align 1
  %99 = getelementptr i8, ptr %98, i32 4
  store ptr %99, ptr %"control value 12.59", align 1
  %100 = load ptr, ptr %"control value 12.52", align 1
  store ptr %100, ptr %"control value 12.60", align 1
  %101 = load ptr, ptr %"control value 12.60", align 1
  %102 = getelementptr i8, ptr %101, i32 4
  store ptr %102, ptr %"control value 12.61", align 1
  %103 = load ptr, ptr %"control value 12.61", align 1
  %104 = load i32, ptr %103, align 1
  store i32 %104, ptr %"control value 12.62", align 1
  %105 = load ptr, ptr %"control value 12.59", align 1
  %106 = load i32, ptr %"control value 12.62", align 1
  store i32 %106, ptr %105, align 1
  %107 = load ptr, ptr %"control value 12.51", align 1
  store ptr %107, ptr %"control value 12.63", align 1
  %108 = load ptr, ptr %"control value 12.63", align 1
  %109 = getelementptr i8, ptr %108, i32 8
  store ptr %109, ptr %"control value 12.64", align 1
  %110 = load ptr, ptr %"control value 12.52", align 1
  store ptr %110, ptr %"control value 12.65", align 1
  %111 = load ptr, ptr %"control value 12.65", align 1
  %112 = getelementptr i8, ptr %111, i32 8
  store ptr %112, ptr %"control value 12.66", align 1
  %113 = load ptr, ptr %"control value 12.66", align 1
  %114 = load i64, ptr %113, align 1
  store i64 %114, ptr %"control value 12.67", align 1
  %115 = load ptr, ptr %"control value 12.64", align 1
  %116 = load i64, ptr %"control value 12.67", align 1
  store i64 %116, ptr %115, align 1
  %117 = load ptr, ptr %"control value 12.51", align 1
  store ptr %117, ptr %"control value 12.68", align 1
  %118 = load ptr, ptr %"control value 12.68", align 1
  %119 = getelementptr i8, ptr %118, i32 16
  store ptr %119, ptr %"control value 12.69", align 1
  %120 = load ptr, ptr %"control value 12.52", align 1
  store ptr %120, ptr %"control value 12.70", align 1
  %121 = load ptr, ptr %"control value 12.70", align 1
  %122 = getelementptr i8, ptr %121, i32 16
  store ptr %122, ptr %"control value 12.71", align 1
  %123 = load ptr, ptr %"control value 12.71", align 1
  %124 = load i64, ptr %123, align 1
  store i64 %124, ptr %"control value 12.72", align 1
  %125 = load ptr, ptr %"control value 12.69", align 1
  %126 = load i64, ptr %"control value 12.72", align 1
  store i64 %126, ptr %125, align 1
  store ptr %"control value 12.50", ptr %"control value 12.73", align 1
  store ptr %"control value 12.48", ptr %"control value 12.74", align 1
  %127 = load i64, ptr %"control value 12.49", align 1
  %128 = load ptr, ptr %"control value 12.73", align 1
  %129 = load ptr, ptr %"control value 12.74", align 1
  call void @tower.fn.float_unpack(i64 %127, ptr %128, ptr %129)
  %130 = load ptr, ptr %"control value 12.47", align 1
  store ptr %130, ptr %"control value 12.75", align 1
  store ptr %"control value 12.48", ptr %"control value 12.76", align 1
  %131 = load ptr, ptr %"control value 12.75", align 1
  store ptr %131, ptr %"control value 12.77", align 1
  %132 = load ptr, ptr %"control value 12.77", align 1
  %133 = getelementptr i8, ptr %132, i32 0
  store ptr %133, ptr %"control value 12.78", align 1
  %134 = load ptr, ptr %"control value 12.76", align 1
  store ptr %134, ptr %"control value 12.79", align 1
  %135 = load ptr, ptr %"control value 12.79", align 1
  %136 = getelementptr i8, ptr %135, i32 0
  store ptr %136, ptr %"control value 12.80", align 1
  %137 = load ptr, ptr %"control value 12.80", align 1
  %138 = load i8, ptr %137, align 1
  store i8 %138, ptr %"control value 12.81", align 1
  %139 = load ptr, ptr %"control value 12.78", align 1
  %140 = load i8, ptr %"control value 12.81", align 1
  store i8 %140, ptr %139, align 1
  %141 = load ptr, ptr %"control value 12.75", align 1
  store ptr %141, ptr %"control value 12.82", align 1
  %142 = load ptr, ptr %"control value 12.82", align 1
  %143 = getelementptr i8, ptr %142, i32 4
  store ptr %143, ptr %"control value 12.83", align 1
  %144 = load ptr, ptr %"control value 12.76", align 1
  store ptr %144, ptr %"control value 12.84", align 1
  %145 = load ptr, ptr %"control value 12.84", align 1
  %146 = getelementptr i8, ptr %145, i32 4
  store ptr %146, ptr %"control value 12.85", align 1
  %147 = load ptr, ptr %"control value 12.85", align 1
  %148 = load i32, ptr %147, align 1
  store i32 %148, ptr %"control value 12.86", align 1
  %149 = load ptr, ptr %"control value 12.83", align 1
  %150 = load i32, ptr %"control value 12.86", align 1
  store i32 %150, ptr %149, align 1
  %151 = load ptr, ptr %"control value 12.75", align 1
  store ptr %151, ptr %"control value 12.87", align 1
  %152 = load ptr, ptr %"control value 12.87", align 1
  %153 = getelementptr i8, ptr %152, i32 8
  store ptr %153, ptr %"control value 12.88", align 1
  %154 = load ptr, ptr %"control value 12.76", align 1
  store ptr %154, ptr %"control value 12.89", align 1
  %155 = load ptr, ptr %"control value 12.89", align 1
  %156 = getelementptr i8, ptr %155, i32 8
  store ptr %156, ptr %"control value 12.90", align 1
  %157 = load ptr, ptr %"control value 12.90", align 1
  %158 = load i64, ptr %157, align 1
  store i64 %158, ptr %"control value 12.91", align 1
  %159 = load ptr, ptr %"control value 12.88", align 1
  %160 = load i64, ptr %"control value 12.91", align 1
  store i64 %160, ptr %159, align 1
  %161 = load ptr, ptr %"control value 12.75", align 1
  store ptr %161, ptr %"control value 12.92", align 1
  %162 = load ptr, ptr %"control value 12.92", align 1
  %163 = getelementptr i8, ptr %162, i32 16
  store ptr %163, ptr %"control value 12.93", align 1
  %164 = load ptr, ptr %"control value 12.76", align 1
  store ptr %164, ptr %"control value 12.94", align 1
  %165 = load ptr, ptr %"control value 12.94", align 1
  %166 = getelementptr i8, ptr %165, i32 16
  store ptr %166, ptr %"control value 12.95", align 1
  %167 = load ptr, ptr %"control value 12.95", align 1
  %168 = load i32, ptr %167, align 1
  store i32 %168, ptr %"control value 12.96", align 1
  %169 = load ptr, ptr %"control value 12.93", align 1
  %170 = load i32, ptr %"control value 12.96", align 1
  store i32 %170, ptr %169, align 1
  store ptr %right, ptr %"control value 12.97", align 1
  %171 = load i64, ptr %b, align 1
  store i64 %171, ptr %"control value 12.99", align 1
  store ptr %"control value 12.100", ptr %"control value 12.101", align 1
  store ptr %layout, ptr %"control value 12.102", align 1
  %172 = load ptr, ptr %"control value 12.101", align 1
  store ptr %172, ptr %"control value 12.103", align 1
  %173 = load ptr, ptr %"control value 12.103", align 1
  %174 = getelementptr i8, ptr %173, i32 0
  store ptr %174, ptr %"control value 12.104", align 1
  %175 = load ptr, ptr %"control value 12.102", align 1
  store ptr %175, ptr %"control value 12.105", align 1
  %176 = load ptr, ptr %"control value 12.105", align 1
  %177 = getelementptr i8, ptr %176, i32 0
  store ptr %177, ptr %"control value 12.106", align 1
  %178 = load ptr, ptr %"control value 12.106", align 1
  %179 = load i32, ptr %178, align 1
  store i32 %179, ptr %"control value 12.107", align 1
  %180 = load ptr, ptr %"control value 12.104", align 1
  %181 = load i32, ptr %"control value 12.107", align 1
  store i32 %181, ptr %180, align 1
  %182 = load ptr, ptr %"control value 12.101", align 1
  store ptr %182, ptr %"control value 12.108", align 1
  %183 = load ptr, ptr %"control value 12.108", align 1
  %184 = getelementptr i8, ptr %183, i32 4
  store ptr %184, ptr %"control value 12.109", align 1
  %185 = load ptr, ptr %"control value 12.102", align 1
  store ptr %185, ptr %"control value 12.110", align 1
  %186 = load ptr, ptr %"control value 12.110", align 1
  %187 = getelementptr i8, ptr %186, i32 4
  store ptr %187, ptr %"control value 12.111", align 1
  %188 = load ptr, ptr %"control value 12.111", align 1
  %189 = load i32, ptr %188, align 1
  store i32 %189, ptr %"control value 12.112", align 1
  %190 = load ptr, ptr %"control value 12.109", align 1
  %191 = load i32, ptr %"control value 12.112", align 1
  store i32 %191, ptr %190, align 1
  %192 = load ptr, ptr %"control value 12.101", align 1
  store ptr %192, ptr %"control value 12.113", align 1
  %193 = load ptr, ptr %"control value 12.113", align 1
  %194 = getelementptr i8, ptr %193, i32 8
  store ptr %194, ptr %"control value 12.114", align 1
  %195 = load ptr, ptr %"control value 12.102", align 1
  store ptr %195, ptr %"control value 12.115", align 1
  %196 = load ptr, ptr %"control value 12.115", align 1
  %197 = getelementptr i8, ptr %196, i32 8
  store ptr %197, ptr %"control value 12.116", align 1
  %198 = load ptr, ptr %"control value 12.116", align 1
  %199 = load i64, ptr %198, align 1
  store i64 %199, ptr %"control value 12.117", align 1
  %200 = load ptr, ptr %"control value 12.114", align 1
  %201 = load i64, ptr %"control value 12.117", align 1
  store i64 %201, ptr %200, align 1
  %202 = load ptr, ptr %"control value 12.101", align 1
  store ptr %202, ptr %"control value 12.118", align 1
  %203 = load ptr, ptr %"control value 12.118", align 1
  %204 = getelementptr i8, ptr %203, i32 16
  store ptr %204, ptr %"control value 12.119", align 1
  %205 = load ptr, ptr %"control value 12.102", align 1
  store ptr %205, ptr %"control value 12.120", align 1
  %206 = load ptr, ptr %"control value 12.120", align 1
  %207 = getelementptr i8, ptr %206, i32 16
  store ptr %207, ptr %"control value 12.121", align 1
  %208 = load ptr, ptr %"control value 12.121", align 1
  %209 = load i64, ptr %208, align 1
  store i64 %209, ptr %"control value 12.122", align 1
  %210 = load ptr, ptr %"control value 12.119", align 1
  %211 = load i64, ptr %"control value 12.122", align 1
  store i64 %211, ptr %210, align 1
  store ptr %"control value 12.100", ptr %"control value 12.123", align 1
  store ptr %"control value 12.98", ptr %"control value 12.124", align 1
  %212 = load i64, ptr %"control value 12.99", align 1
  %213 = load ptr, ptr %"control value 12.123", align 1
  %214 = load ptr, ptr %"control value 12.124", align 1
  call void @tower.fn.float_unpack(i64 %212, ptr %213, ptr %214)
  %215 = load ptr, ptr %"control value 12.97", align 1
  store ptr %215, ptr %"control value 12.125", align 1
  store ptr %"control value 12.98", ptr %"control value 12.126", align 1
  %216 = load ptr, ptr %"control value 12.125", align 1
  store ptr %216, ptr %"control value 12.127", align 1
  %217 = load ptr, ptr %"control value 12.127", align 1
  %218 = getelementptr i8, ptr %217, i32 0
  store ptr %218, ptr %"control value 12.128", align 1
  %219 = load ptr, ptr %"control value 12.126", align 1
  store ptr %219, ptr %"control value 12.129", align 1
  %220 = load ptr, ptr %"control value 12.129", align 1
  %221 = getelementptr i8, ptr %220, i32 0
  store ptr %221, ptr %"control value 12.130", align 1
  %222 = load ptr, ptr %"control value 12.130", align 1
  %223 = load i8, ptr %222, align 1
  store i8 %223, ptr %"control value 12.131", align 1
  %224 = load ptr, ptr %"control value 12.128", align 1
  %225 = load i8, ptr %"control value 12.131", align 1
  store i8 %225, ptr %224, align 1
  %226 = load ptr, ptr %"control value 12.125", align 1
  store ptr %226, ptr %"control value 12.132", align 1
  %227 = load ptr, ptr %"control value 12.132", align 1
  %228 = getelementptr i8, ptr %227, i32 4
  store ptr %228, ptr %"control value 12.133", align 1
  %229 = load ptr, ptr %"control value 12.126", align 1
  store ptr %229, ptr %"control value 12.134", align 1
  %230 = load ptr, ptr %"control value 12.134", align 1
  %231 = getelementptr i8, ptr %230, i32 4
  store ptr %231, ptr %"control value 12.135", align 1
  %232 = load ptr, ptr %"control value 12.135", align 1
  %233 = load i32, ptr %232, align 1
  store i32 %233, ptr %"control value 12.136", align 1
  %234 = load ptr, ptr %"control value 12.133", align 1
  %235 = load i32, ptr %"control value 12.136", align 1
  store i32 %235, ptr %234, align 1
  %236 = load ptr, ptr %"control value 12.125", align 1
  store ptr %236, ptr %"control value 12.137", align 1
  %237 = load ptr, ptr %"control value 12.137", align 1
  %238 = getelementptr i8, ptr %237, i32 8
  store ptr %238, ptr %"control value 12.138", align 1
  %239 = load ptr, ptr %"control value 12.126", align 1
  store ptr %239, ptr %"control value 12.139", align 1
  %240 = load ptr, ptr %"control value 12.139", align 1
  %241 = getelementptr i8, ptr %240, i32 8
  store ptr %241, ptr %"control value 12.140", align 1
  %242 = load ptr, ptr %"control value 12.140", align 1
  %243 = load i64, ptr %242, align 1
  store i64 %243, ptr %"control value 12.141", align 1
  %244 = load ptr, ptr %"control value 12.138", align 1
  %245 = load i64, ptr %"control value 12.141", align 1
  store i64 %245, ptr %244, align 1
  %246 = load ptr, ptr %"control value 12.125", align 1
  store ptr %246, ptr %"control value 12.142", align 1
  %247 = load ptr, ptr %"control value 12.142", align 1
  %248 = getelementptr i8, ptr %247, i32 16
  store ptr %248, ptr %"control value 12.143", align 1
  %249 = load ptr, ptr %"control value 12.126", align 1
  store ptr %249, ptr %"control value 12.144", align 1
  %250 = load ptr, ptr %"control value 12.144", align 1
  %251 = getelementptr i8, ptr %250, i32 16
  store ptr %251, ptr %"control value 12.145", align 1
  %252 = load ptr, ptr %"control value 12.145", align 1
  %253 = load i32, ptr %252, align 1
  store i32 %253, ptr %"control value 12.146", align 1
  %254 = load ptr, ptr %"control value 12.143", align 1
  %255 = load i32, ptr %"control value 12.146", align 1
  store i32 %255, ptr %254, align 1
  %256 = getelementptr i8, ptr %left, i32 0
  %257 = load i8, ptr %256, align 1
  store i8 %257, ptr %"control value 12.147", align 1
  %258 = getelementptr i8, ptr %right, i32 0
  %259 = load i8, ptr %258, align 1
  store i8 %259, ptr %"control value 12.148", align 1
  %260 = load i8, ptr %"control value 12.147", align 1
  %261 = load i8, ptr %"control value 12.148", align 1
  %262 = icmp ne i8 %260, %261
  %263 = zext i1 %262 to i8
  store i8 %263, ptr %"control value 12.149", align 1
  %264 = load i8, ptr %"control value 12.149", align 1
  store i8 %264, ptr %negative, align 1
  %265 = getelementptr i8, ptr %left, i32 4
  %266 = load i32, ptr %265, align 1
  store i32 %266, ptr %"control value 12.150", align 1
  %267 = load i32, ptr %"control value 12.150", align 1
  %268 = icmp eq i32 %267, 3
  %269 = zext i1 %268 to i8
  store i8 %269, ptr %"control value 12.151", align 1
  %270 = load i8, ptr %"control value 12.151", align 1
  store i8 %270, ptr %"control value 12.152", align 1
  %271 = load i8, ptr %"control value 12.151", align 1
  %272 = icmp ne i8 %271, 0
  br i1 %272, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %273 = getelementptr i8, ptr %right, i32 4
  %274 = load i32, ptr %273, align 1
  store i32 %274, ptr %"control value 12.153", align 1
  %275 = load i32, ptr %"control value 12.153", align 1
  %276 = icmp eq i32 %275, 3
  %277 = zext i1 %276 to i8
  store i8 %277, ptr %"control value 12.154", align 1
  %278 = load i8, ptr %"control value 12.154", align 1
  store i8 %278, ptr %"control value 12.152", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %279 = load i8, ptr %"control value 12.152", align 1
  %280 = icmp ne i8 %279, 0
  br i1 %280, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  store ptr %"control value 12.155", ptr %"control value 12.156", align 1
  store ptr %layout, ptr %"control value 12.157", align 1
  %281 = load ptr, ptr %"control value 12.156", align 1
  store ptr %281, ptr %"control value 12.158", align 1
  %282 = load ptr, ptr %"control value 12.158", align 1
  %283 = getelementptr i8, ptr %282, i32 0
  store ptr %283, ptr %"control value 12.159", align 1
  %284 = load ptr, ptr %"control value 12.157", align 1
  store ptr %284, ptr %"control value 12.160", align 1
  %285 = load ptr, ptr %"control value 12.160", align 1
  %286 = getelementptr i8, ptr %285, i32 0
  store ptr %286, ptr %"control value 12.161", align 1
  %287 = load ptr, ptr %"control value 12.161", align 1
  %288 = load i32, ptr %287, align 1
  store i32 %288, ptr %"control value 12.162", align 1
  %289 = load ptr, ptr %"control value 12.159", align 1
  %290 = load i32, ptr %"control value 12.162", align 1
  store i32 %290, ptr %289, align 1
  %291 = load ptr, ptr %"control value 12.156", align 1
  store ptr %291, ptr %"control value 12.163", align 1
  %292 = load ptr, ptr %"control value 12.163", align 1
  %293 = getelementptr i8, ptr %292, i32 4
  store ptr %293, ptr %"control value 12.164", align 1
  %294 = load ptr, ptr %"control value 12.157", align 1
  store ptr %294, ptr %"control value 12.165", align 1
  %295 = load ptr, ptr %"control value 12.165", align 1
  %296 = getelementptr i8, ptr %295, i32 4
  store ptr %296, ptr %"control value 12.166", align 1
  %297 = load ptr, ptr %"control value 12.166", align 1
  %298 = load i32, ptr %297, align 1
  store i32 %298, ptr %"control value 12.167", align 1
  %299 = load ptr, ptr %"control value 12.164", align 1
  %300 = load i32, ptr %"control value 12.167", align 1
  store i32 %300, ptr %299, align 1
  %301 = load ptr, ptr %"control value 12.156", align 1
  store ptr %301, ptr %"control value 12.168", align 1
  %302 = load ptr, ptr %"control value 12.168", align 1
  %303 = getelementptr i8, ptr %302, i32 8
  store ptr %303, ptr %"control value 12.169", align 1
  %304 = load ptr, ptr %"control value 12.157", align 1
  store ptr %304, ptr %"control value 12.170", align 1
  %305 = load ptr, ptr %"control value 12.170", align 1
  %306 = getelementptr i8, ptr %305, i32 8
  store ptr %306, ptr %"control value 12.171", align 1
  %307 = load ptr, ptr %"control value 12.171", align 1
  %308 = load i64, ptr %307, align 1
  store i64 %308, ptr %"control value 12.172", align 1
  %309 = load ptr, ptr %"control value 12.169", align 1
  %310 = load i64, ptr %"control value 12.172", align 1
  store i64 %310, ptr %309, align 1
  %311 = load ptr, ptr %"control value 12.156", align 1
  store ptr %311, ptr %"control value 12.173", align 1
  %312 = load ptr, ptr %"control value 12.173", align 1
  %313 = getelementptr i8, ptr %312, i32 16
  store ptr %313, ptr %"control value 12.174", align 1
  %314 = load ptr, ptr %"control value 12.157", align 1
  store ptr %314, ptr %"control value 12.175", align 1
  %315 = load ptr, ptr %"control value 12.175", align 1
  %316 = getelementptr i8, ptr %315, i32 16
  store ptr %316, ptr %"control value 12.176", align 1
  %317 = load ptr, ptr %"control value 12.176", align 1
  %318 = load i64, ptr %317, align 1
  store i64 %318, ptr %"control value 12.177", align 1
  %319 = load ptr, ptr %"control value 12.174", align 1
  %320 = load i64, ptr %"control value 12.177", align 1
  store i64 %320, ptr %319, align 1
  store ptr %"control value 12.155", ptr %"control value 12.178", align 1
  %321 = load ptr, ptr %"control value 12.178", align 1
  %322 = call i64 @tower.fn.float_nan(ptr %321)
  store i64 %322, ptr %"control value 12.179", align 1
  %323 = load i64, ptr %"control value 12.179", align 1
  ret i64 %323

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %324 = getelementptr i8, ptr %left, i32 4
  %325 = load i32, ptr %324, align 1
  store i32 %325, ptr %"control value 12.180", align 1
  %326 = load i32, ptr %"control value 12.180", align 1
  %327 = icmp eq i32 %326, 2
  %328 = zext i1 %327 to i8
  store i8 %328, ptr %"control value 12.181", align 1
  %329 = load i8, ptr %"control value 12.181", align 1
  store i8 %329, ptr %"control value 12.182", align 1
  %330 = load i8, ptr %"control value 12.181", align 1
  %331 = icmp ne i8 %330, 0
  br i1 %331, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %332 = getelementptr i8, ptr %right, i32 4
  %333 = load i32, ptr %332, align 1
  store i32 %333, ptr %"control value 12.183", align 1
  %334 = load i32, ptr %"control value 12.183", align 1
  %335 = icmp eq i32 %334, 2
  %336 = zext i1 %335 to i8
  store i8 %336, ptr %"control value 12.184", align 1
  %337 = load i8, ptr %"control value 12.184", align 1
  store i8 %337, ptr %"control value 12.182", align 1
  br label %if.end6

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5, %if.body4
  %338 = load i8, ptr %"control value 12.182", align 1
  store i8 %338, ptr %"control value 12.185", align 1
  %339 = load i8, ptr %"control value 12.182", align 1
  %340 = icmp ne i8 %339, 0
  br i1 %340, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  br label %if.end9

if.else8:                                         ; preds = %if.end6
  %341 = getelementptr i8, ptr %left, i32 4
  %342 = load i32, ptr %341, align 1
  store i32 %342, ptr %"control value 12.186", align 1
  %343 = load i32, ptr %"control value 12.186", align 1
  %344 = icmp eq i32 %343, 0
  %345 = zext i1 %344 to i8
  store i8 %345, ptr %"control value 12.187", align 1
  %346 = load i8, ptr %"control value 12.187", align 1
  store i8 %346, ptr %"control value 12.188", align 1
  %347 = load i8, ptr %"control value 12.187", align 1
  %348 = icmp ne i8 %347, 0
  br i1 %348, label %if.body10, label %if.else11

if.end9:                                          ; preds = %if.end12, %if.body7
  %349 = load i8, ptr %"control value 12.185", align 1
  %350 = icmp ne i8 %349, 0
  br i1 %350, label %if.body13, label %if.else14

if.body10:                                        ; preds = %if.else8
  %351 = getelementptr i8, ptr %right, i32 4
  %352 = load i32, ptr %351, align 1
  store i32 %352, ptr %"control value 12.189", align 1
  %353 = load i32, ptr %"control value 12.189", align 1
  %354 = icmp eq i32 %353, 0
  %355 = zext i1 %354 to i8
  store i8 %355, ptr %"control value 12.190", align 1
  %356 = load i8, ptr %"control value 12.190", align 1
  store i8 %356, ptr %"control value 12.188", align 1
  br label %if.end12

if.else11:                                        ; preds = %if.else8
  br label %if.end12

if.end12:                                         ; preds = %if.else11, %if.body10
  %357 = load i8, ptr %"control value 12.188", align 1
  store i8 %357, ptr %"control value 12.185", align 1
  br label %if.end9

if.body13:                                        ; preds = %if.end9
  store ptr %"control value 12.191", ptr %"control value 12.192", align 1
  store ptr %layout, ptr %"control value 12.193", align 1
  %358 = load ptr, ptr %"control value 12.192", align 1
  store ptr %358, ptr %"control value 12.194", align 1
  %359 = load ptr, ptr %"control value 12.194", align 1
  %360 = getelementptr i8, ptr %359, i32 0
  store ptr %360, ptr %"control value 12.195", align 1
  %361 = load ptr, ptr %"control value 12.193", align 1
  store ptr %361, ptr %"control value 12.196", align 1
  %362 = load ptr, ptr %"control value 12.196", align 1
  %363 = getelementptr i8, ptr %362, i32 0
  store ptr %363, ptr %"control value 12.197", align 1
  %364 = load ptr, ptr %"control value 12.197", align 1
  %365 = load i32, ptr %364, align 1
  store i32 %365, ptr %"control value 12.198", align 1
  %366 = load ptr, ptr %"control value 12.195", align 1
  %367 = load i32, ptr %"control value 12.198", align 1
  store i32 %367, ptr %366, align 1
  %368 = load ptr, ptr %"control value 12.192", align 1
  store ptr %368, ptr %"control value 12.199", align 1
  %369 = load ptr, ptr %"control value 12.199", align 1
  %370 = getelementptr i8, ptr %369, i32 4
  store ptr %370, ptr %"control value 12.200", align 1
  %371 = load ptr, ptr %"control value 12.193", align 1
  store ptr %371, ptr %"control value 12.201", align 1
  %372 = load ptr, ptr %"control value 12.201", align 1
  %373 = getelementptr i8, ptr %372, i32 4
  store ptr %373, ptr %"control value 12.202", align 1
  %374 = load ptr, ptr %"control value 12.202", align 1
  %375 = load i32, ptr %374, align 1
  store i32 %375, ptr %"control value 12.203", align 1
  %376 = load ptr, ptr %"control value 12.200", align 1
  %377 = load i32, ptr %"control value 12.203", align 1
  store i32 %377, ptr %376, align 1
  %378 = load ptr, ptr %"control value 12.192", align 1
  store ptr %378, ptr %"control value 12.204", align 1
  %379 = load ptr, ptr %"control value 12.204", align 1
  %380 = getelementptr i8, ptr %379, i32 8
  store ptr %380, ptr %"control value 12.205", align 1
  %381 = load ptr, ptr %"control value 12.193", align 1
  store ptr %381, ptr %"control value 12.206", align 1
  %382 = load ptr, ptr %"control value 12.206", align 1
  %383 = getelementptr i8, ptr %382, i32 8
  store ptr %383, ptr %"control value 12.207", align 1
  %384 = load ptr, ptr %"control value 12.207", align 1
  %385 = load i64, ptr %384, align 1
  store i64 %385, ptr %"control value 12.208", align 1
  %386 = load ptr, ptr %"control value 12.205", align 1
  %387 = load i64, ptr %"control value 12.208", align 1
  store i64 %387, ptr %386, align 1
  %388 = load ptr, ptr %"control value 12.192", align 1
  store ptr %388, ptr %"control value 12.209", align 1
  %389 = load ptr, ptr %"control value 12.209", align 1
  %390 = getelementptr i8, ptr %389, i32 16
  store ptr %390, ptr %"control value 12.210", align 1
  %391 = load ptr, ptr %"control value 12.193", align 1
  store ptr %391, ptr %"control value 12.211", align 1
  %392 = load ptr, ptr %"control value 12.211", align 1
  %393 = getelementptr i8, ptr %392, i32 16
  store ptr %393, ptr %"control value 12.212", align 1
  %394 = load ptr, ptr %"control value 12.212", align 1
  %395 = load i64, ptr %394, align 1
  store i64 %395, ptr %"control value 12.213", align 1
  %396 = load ptr, ptr %"control value 12.210", align 1
  %397 = load i64, ptr %"control value 12.213", align 1
  store i64 %397, ptr %396, align 1
  store ptr %"control value 12.191", ptr %"control value 12.214", align 1
  %398 = load ptr, ptr %"control value 12.214", align 1
  %399 = call i64 @tower.fn.float_nan(ptr %398)
  store i64 %399, ptr %"control value 12.215", align 1
  %400 = load i64, ptr %"control value 12.215", align 1
  ret i64 %400

if.else14:                                        ; preds = %if.end9
  br label %if.end15

if.end15:                                         ; preds = %if.else14
  %401 = getelementptr i8, ptr %left, i32 4
  %402 = load i32, ptr %401, align 1
  store i32 %402, ptr %"control value 12.216", align 1
  %403 = load i32, ptr %"control value 12.216", align 1
  %404 = icmp eq i32 %403, 2
  %405 = zext i1 %404 to i8
  store i8 %405, ptr %"control value 12.217", align 1
  %406 = load i8, ptr %"control value 12.217", align 1
  store i8 %406, ptr %"control value 12.218", align 1
  %407 = load i8, ptr %"control value 12.217", align 1
  %408 = icmp ne i8 %407, 0
  br i1 %408, label %if.body16, label %if.else17

if.body16:                                        ; preds = %if.end15
  br label %if.end18

if.else17:                                        ; preds = %if.end15
  %409 = getelementptr i8, ptr %right, i32 4
  %410 = load i32, ptr %409, align 1
  store i32 %410, ptr %"control value 12.219", align 1
  %411 = load i32, ptr %"control value 12.219", align 1
  %412 = icmp eq i32 %411, 0
  %413 = zext i1 %412 to i8
  store i8 %413, ptr %"control value 12.220", align 1
  %414 = load i8, ptr %"control value 12.220", align 1
  store i8 %414, ptr %"control value 12.218", align 1
  br label %if.end18

if.end18:                                         ; preds = %if.else17, %if.body16
  %415 = load i8, ptr %"control value 12.218", align 1
  %416 = icmp ne i8 %415, 0
  br i1 %416, label %if.body19, label %if.else20

if.body19:                                        ; preds = %if.end18
  %417 = getelementptr i8, ptr %layout, i32 16
  %418 = load i64, ptr %417, align 1
  store i64 %418, ptr %"control value 12.221", align 1
  %419 = load i8, ptr %negative, align 1
  store i8 %419, ptr %"control value 12.222", align 1
  store ptr %"control value 12.223", ptr %"control value 12.224", align 1
  store ptr %layout, ptr %"control value 12.225", align 1
  %420 = load ptr, ptr %"control value 12.224", align 1
  store ptr %420, ptr %"control value 12.226", align 1
  %421 = load ptr, ptr %"control value 12.226", align 1
  %422 = getelementptr i8, ptr %421, i32 0
  store ptr %422, ptr %"control value 12.227", align 1
  %423 = load ptr, ptr %"control value 12.225", align 1
  store ptr %423, ptr %"control value 12.228", align 1
  %424 = load ptr, ptr %"control value 12.228", align 1
  %425 = getelementptr i8, ptr %424, i32 0
  store ptr %425, ptr %"control value 12.229", align 1
  %426 = load ptr, ptr %"control value 12.229", align 1
  %427 = load i32, ptr %426, align 1
  store i32 %427, ptr %"control value 12.230", align 1
  %428 = load ptr, ptr %"control value 12.227", align 1
  %429 = load i32, ptr %"control value 12.230", align 1
  store i32 %429, ptr %428, align 1
  %430 = load ptr, ptr %"control value 12.224", align 1
  store ptr %430, ptr %"control value 12.231", align 1
  %431 = load ptr, ptr %"control value 12.231", align 1
  %432 = getelementptr i8, ptr %431, i32 4
  store ptr %432, ptr %"control value 12.232", align 1
  %433 = load ptr, ptr %"control value 12.225", align 1
  store ptr %433, ptr %"control value 12.233", align 1
  %434 = load ptr, ptr %"control value 12.233", align 1
  %435 = getelementptr i8, ptr %434, i32 4
  store ptr %435, ptr %"control value 12.234", align 1
  %436 = load ptr, ptr %"control value 12.234", align 1
  %437 = load i32, ptr %436, align 1
  store i32 %437, ptr %"control value 12.235", align 1
  %438 = load ptr, ptr %"control value 12.232", align 1
  %439 = load i32, ptr %"control value 12.235", align 1
  store i32 %439, ptr %438, align 1
  %440 = load ptr, ptr %"control value 12.224", align 1
  store ptr %440, ptr %"control value 12.236", align 1
  %441 = load ptr, ptr %"control value 12.236", align 1
  %442 = getelementptr i8, ptr %441, i32 8
  store ptr %442, ptr %"control value 12.237", align 1
  %443 = load ptr, ptr %"control value 12.225", align 1
  store ptr %443, ptr %"control value 12.238", align 1
  %444 = load ptr, ptr %"control value 12.238", align 1
  %445 = getelementptr i8, ptr %444, i32 8
  store ptr %445, ptr %"control value 12.239", align 1
  %446 = load ptr, ptr %"control value 12.239", align 1
  %447 = load i64, ptr %446, align 1
  store i64 %447, ptr %"control value 12.240", align 1
  %448 = load ptr, ptr %"control value 12.237", align 1
  %449 = load i64, ptr %"control value 12.240", align 1
  store i64 %449, ptr %448, align 1
  %450 = load ptr, ptr %"control value 12.224", align 1
  store ptr %450, ptr %"control value 12.241", align 1
  %451 = load ptr, ptr %"control value 12.241", align 1
  %452 = getelementptr i8, ptr %451, i32 16
  store ptr %452, ptr %"control value 12.242", align 1
  %453 = load ptr, ptr %"control value 12.225", align 1
  store ptr %453, ptr %"control value 12.243", align 1
  %454 = load ptr, ptr %"control value 12.243", align 1
  %455 = getelementptr i8, ptr %454, i32 16
  store ptr %455, ptr %"control value 12.244", align 1
  %456 = load ptr, ptr %"control value 12.244", align 1
  %457 = load i64, ptr %456, align 1
  store i64 %457, ptr %"control value 12.245", align 1
  %458 = load ptr, ptr %"control value 12.242", align 1
  %459 = load i64, ptr %"control value 12.245", align 1
  store i64 %459, ptr %458, align 1
  store ptr %"control value 12.223", ptr %"control value 12.246", align 1
  %460 = load i64, ptr %"control value 12.221", align 1
  %461 = load i8, ptr %"control value 12.222", align 1
  %462 = load ptr, ptr %"control value 12.246", align 1
  %463 = call i64 @tower.fn.float_signed(i64 %460, i8 zeroext %461, ptr %462)
  store i64 %463, ptr %"control value 12.247", align 1
  %464 = load i64, ptr %"control value 12.247", align 1
  ret i64 %464

if.else20:                                        ; preds = %if.end18
  br label %if.end21

if.end21:                                         ; preds = %if.else20
  %465 = getelementptr i8, ptr %left, i32 4
  %466 = load i32, ptr %465, align 1
  store i32 %466, ptr %"control value 12.248", align 1
  %467 = load i32, ptr %"control value 12.248", align 1
  %468 = icmp eq i32 %467, 0
  %469 = zext i1 %468 to i8
  store i8 %469, ptr %"control value 12.249", align 1
  %470 = load i8, ptr %"control value 12.249", align 1
  store i8 %470, ptr %"control value 12.250", align 1
  %471 = load i8, ptr %"control value 12.249", align 1
  %472 = icmp ne i8 %471, 0
  br i1 %472, label %if.body22, label %if.else23

if.body22:                                        ; preds = %if.end21
  br label %if.end24

if.else23:                                        ; preds = %if.end21
  %473 = getelementptr i8, ptr %right, i32 4
  %474 = load i32, ptr %473, align 1
  store i32 %474, ptr %"control value 12.251", align 1
  %475 = load i32, ptr %"control value 12.251", align 1
  %476 = icmp eq i32 %475, 2
  %477 = zext i1 %476 to i8
  store i8 %477, ptr %"control value 12.252", align 1
  %478 = load i8, ptr %"control value 12.252", align 1
  store i8 %478, ptr %"control value 12.250", align 1
  br label %if.end24

if.end24:                                         ; preds = %if.else23, %if.body22
  %479 = load i8, ptr %"control value 12.250", align 1
  %480 = icmp ne i8 %479, 0
  br i1 %480, label %if.body25, label %if.else26

if.body25:                                        ; preds = %if.end24
  %481 = load i8, ptr %negative, align 1
  store i8 %481, ptr %"control value 12.253", align 1
  store ptr %"control value 12.254", ptr %"control value 12.255", align 1
  store ptr %layout, ptr %"control value 12.256", align 1
  %482 = load ptr, ptr %"control value 12.255", align 1
  store ptr %482, ptr %"control value 12.257", align 1
  %483 = load ptr, ptr %"control value 12.257", align 1
  %484 = getelementptr i8, ptr %483, i32 0
  store ptr %484, ptr %"control value 12.258", align 1
  %485 = load ptr, ptr %"control value 12.256", align 1
  store ptr %485, ptr %"control value 12.259", align 1
  %486 = load ptr, ptr %"control value 12.259", align 1
  %487 = getelementptr i8, ptr %486, i32 0
  store ptr %487, ptr %"control value 12.260", align 1
  %488 = load ptr, ptr %"control value 12.260", align 1
  %489 = load i32, ptr %488, align 1
  store i32 %489, ptr %"control value 12.261", align 1
  %490 = load ptr, ptr %"control value 12.258", align 1
  %491 = load i32, ptr %"control value 12.261", align 1
  store i32 %491, ptr %490, align 1
  %492 = load ptr, ptr %"control value 12.255", align 1
  store ptr %492, ptr %"control value 12.262", align 1
  %493 = load ptr, ptr %"control value 12.262", align 1
  %494 = getelementptr i8, ptr %493, i32 4
  store ptr %494, ptr %"control value 12.263", align 1
  %495 = load ptr, ptr %"control value 12.256", align 1
  store ptr %495, ptr %"control value 12.264", align 1
  %496 = load ptr, ptr %"control value 12.264", align 1
  %497 = getelementptr i8, ptr %496, i32 4
  store ptr %497, ptr %"control value 12.265", align 1
  %498 = load ptr, ptr %"control value 12.265", align 1
  %499 = load i32, ptr %498, align 1
  store i32 %499, ptr %"control value 12.266", align 1
  %500 = load ptr, ptr %"control value 12.263", align 1
  %501 = load i32, ptr %"control value 12.266", align 1
  store i32 %501, ptr %500, align 1
  %502 = load ptr, ptr %"control value 12.255", align 1
  store ptr %502, ptr %"control value 12.267", align 1
  %503 = load ptr, ptr %"control value 12.267", align 1
  %504 = getelementptr i8, ptr %503, i32 8
  store ptr %504, ptr %"control value 12.268", align 1
  %505 = load ptr, ptr %"control value 12.256", align 1
  store ptr %505, ptr %"control value 12.269", align 1
  %506 = load ptr, ptr %"control value 12.269", align 1
  %507 = getelementptr i8, ptr %506, i32 8
  store ptr %507, ptr %"control value 12.270", align 1
  %508 = load ptr, ptr %"control value 12.270", align 1
  %509 = load i64, ptr %508, align 1
  store i64 %509, ptr %"control value 12.271", align 1
  %510 = load ptr, ptr %"control value 12.268", align 1
  %511 = load i64, ptr %"control value 12.271", align 1
  store i64 %511, ptr %510, align 1
  %512 = load ptr, ptr %"control value 12.255", align 1
  store ptr %512, ptr %"control value 12.272", align 1
  %513 = load ptr, ptr %"control value 12.272", align 1
  %514 = getelementptr i8, ptr %513, i32 16
  store ptr %514, ptr %"control value 12.273", align 1
  %515 = load ptr, ptr %"control value 12.256", align 1
  store ptr %515, ptr %"control value 12.274", align 1
  %516 = load ptr, ptr %"control value 12.274", align 1
  %517 = getelementptr i8, ptr %516, i32 16
  store ptr %517, ptr %"control value 12.275", align 1
  %518 = load ptr, ptr %"control value 12.275", align 1
  %519 = load i64, ptr %518, align 1
  store i64 %519, ptr %"control value 12.276", align 1
  %520 = load ptr, ptr %"control value 12.273", align 1
  %521 = load i64, ptr %"control value 12.276", align 1
  store i64 %521, ptr %520, align 1
  store ptr %"control value 12.254", ptr %"control value 12.277", align 1
  %522 = load i8, ptr %"control value 12.253", align 1
  %523 = load ptr, ptr %"control value 12.277", align 1
  %524 = call i64 @tower.fn.float_signed(i64 0, i8 zeroext %522, ptr %523)
  store i64 %524, ptr %"control value 12.278", align 1
  %525 = load i64, ptr %"control value 12.278", align 1
  ret i64 %525

if.else26:                                        ; preds = %if.end24
  br label %if.end27

if.end27:                                         ; preds = %if.else26
  %526 = getelementptr i8, ptr %left, i32 16
  %527 = load i32, ptr %526, align 1
  store i32 %527, ptr %"control value 12.279", align 1
  %528 = getelementptr i8, ptr %right, i32 16
  %529 = load i32, ptr %528, align 1
  store i32 %529, ptr %"control value 12.280", align 1
  %530 = load i32, ptr %"control value 12.279", align 1
  %531 = load i32, ptr %"control value 12.280", align 1
  %532 = sub i32 %530, %531
  store i32 %532, ptr %"control value 12.281", align 1
  %533 = load i32, ptr %"control value 12.281", align 1
  store i32 %533, ptr %exponent, align 1
  %534 = getelementptr i8, ptr %left, i32 8
  %535 = load i64, ptr %534, align 1
  store i64 %535, ptr %"control value 12.282", align 1
  %536 = load i64, ptr %"control value 12.282", align 1
  store i64 %536, ptr %remainder, align 1
  %537 = load i64, ptr %remainder, align 1
  store i64 %537, ptr %"control value 12.283", align 1
  %538 = getelementptr i8, ptr %right, i32 8
  %539 = load i64, ptr %538, align 1
  store i64 %539, ptr %"control value 12.284", align 1
  %540 = load i64, ptr %"control value 12.283", align 1
  %541 = load i64, ptr %"control value 12.284", align 1
  %542 = icmp ult i64 %540, %541
  %543 = zext i1 %542 to i8
  store i8 %543, ptr %"control value 12.285", align 1
  %544 = load i8, ptr %"control value 12.285", align 1
  %545 = icmp ne i8 %544, 0
  br i1 %545, label %if.body28, label %if.else29

if.body28:                                        ; preds = %if.end27
  store ptr %remainder, ptr %"control value 12.286", align 1
  %546 = load ptr, ptr %"control value 12.286", align 1
  %547 = load i64, ptr %546, align 1
  store i64 %547, ptr %"control value 12.287", align 1
  store i32 1, ptr %"control value 12.288", align 1
  %548 = load i32, ptr %"control value 12.288", align 1
  store i32 %548, ptr %"control value 12.289", align 1
  %549 = load i64, ptr %"control value 12.287", align 1
  store i64 %549, ptr %"control value 12.290", align 1
  br label %loop

if.else29:                                        ; preds = %if.end27
  br label %if.end30

if.end30:                                         ; preds = %loop.end, %if.else29
  store i64 1, ptr %quotient, align 1
  store ptr %remainder, ptr %"control value 12.297", align 1
  %550 = load ptr, ptr %"control value 12.297", align 1
  %551 = load i64, ptr %550, align 1
  store i64 %551, ptr %"control value 12.298", align 1
  %552 = getelementptr i8, ptr %right, i32 8
  %553 = load i64, ptr %552, align 1
  store i64 %553, ptr %"control value 12.299", align 1
  %554 = load i64, ptr %"control value 12.298", align 1
  %555 = load i64, ptr %"control value 12.299", align 1
  %556 = sub i64 %554, %555
  store i64 %556, ptr %"control value 12.300", align 1
  %557 = load ptr, ptr %"control value 12.297", align 1
  %558 = load i64, ptr %"control value 12.300", align 1
  store i64 %558, ptr %557, align 1
  store i32 0, ptr %bit, align 1
  br label %loop34

loop:                                             ; preds = %if.end33, %if.body28
  %559 = load i32, ptr %"control value 12.289", align 1
  %560 = icmp eq i32 %559, 0
  %561 = zext i1 %560 to i8
  store i8 %561, ptr %"control value 12.291", align 1
  %562 = load i8, ptr %"control value 12.291", align 1
  %563 = icmp ne i8 %562, 0
  br i1 %563, label %if.body31, label %if.else32

loop.end:                                         ; preds = %if.body31
  %564 = load ptr, ptr %"control value 12.286", align 1
  %565 = load i64, ptr %"control value 12.290", align 1
  store i64 %565, ptr %564, align 1
  store ptr %exponent, ptr %"control value 12.294", align 1
  %566 = load ptr, ptr %"control value 12.294", align 1
  %567 = load i32, ptr %566, align 1
  store i32 %567, ptr %"control value 12.295", align 1
  %568 = load i32, ptr %"control value 12.295", align 1
  %569 = sub i32 %568, 1
  store i32 %569, ptr %"control value 12.296", align 1
  %570 = load ptr, ptr %"control value 12.294", align 1
  %571 = load i32, ptr %"control value 12.296", align 1
  store i32 %571, ptr %570, align 1
  br label %if.end30

if.body31:                                        ; preds = %loop
  br label %loop.end

if.else32:                                        ; preds = %loop
  br label %if.end33

if.end33:                                         ; preds = %if.else32
  %572 = load i64, ptr %"control value 12.290", align 1
  %573 = mul i64 %572, 2
  store i64 %573, ptr %"control value 12.292", align 1
  %574 = load i64, ptr %"control value 12.292", align 1
  store i64 %574, ptr %"control value 12.290", align 1
  %575 = load i32, ptr %"control value 12.289", align 1
  %576 = sub i32 %575, 1
  store i32 %576, ptr %"control value 12.293", align 1
  %577 = load i32, ptr %"control value 12.293", align 1
  store i32 %577, ptr %"control value 12.289", align 1
  br label %loop

loop34:                                           ; preds = %if.end38, %if.end30
  %578 = load i32, ptr %bit, align 1
  store i32 %578, ptr %"control value 12.301", align 1
  %579 = getelementptr i8, ptr %layout, i32 0
  %580 = load i32, ptr %579, align 1
  store i32 %580, ptr %"control value 12.302", align 1
  store i32 3, ptr %"control value 12.303", align 1
  %581 = load i32, ptr %"control value 12.302", align 1
  %582 = load i32, ptr %"control value 12.303", align 1
  %583 = add i32 %581, %582
  store i32 %583, ptr %"control value 12.304", align 1
  %584 = load i32, ptr %"control value 12.301", align 1
  %585 = load i32, ptr %"control value 12.304", align 1
  %586 = icmp ult i32 %584, %585
  %587 = zext i1 %586 to i8
  store i8 %587, ptr %"control value 12.305", align 1
  %588 = load i8, ptr %"control value 12.305", align 1
  store i8 %588, ptr %"control check 12.0", align 1
  %589 = load i8, ptr %"control check 12.0", align 1
  store i8 %589, ptr %"control value 12.306", align 1
  %590 = load i8, ptr %"control value 12.306", align 1
  %591 = icmp ne i8 %590, 0
  br i1 %591, label %if.body36, label %if.else37

loop.end35:                                       ; preds = %if.else37
  store ptr %quotient, ptr %"control value 12.336", align 1
  %592 = load ptr, ptr %"control value 12.336", align 1
  %593 = load i64, ptr %592, align 1
  store i64 %593, ptr %"control value 12.337", align 1
  %594 = load i64, ptr %remainder, align 1
  store i64 %594, ptr %"control value 12.338", align 1
  %595 = load i64, ptr %"control value 12.338", align 1
  %596 = icmp ne i64 %595, 0
  %597 = zext i1 %596 to i8
  store i8 %597, ptr %"control value 12.339", align 1
  %598 = load i8, ptr %"control value 12.339", align 1
  %599 = zext i8 %598 to i64
  %600 = icmp ule i64 %599, -1
  %601 = and i1 true, %600
  br i1 %601, label %valid, label %error

if.body36:                                        ; preds = %loop34
  store ptr %remainder, ptr %"control value 12.307", align 1
  %602 = load ptr, ptr %"control value 12.307", align 1
  %603 = load i64, ptr %602, align 1
  store i64 %603, ptr %"control value 12.308", align 1
  store i32 1, ptr %"control value 12.309", align 1
  %604 = load i32, ptr %"control value 12.309", align 1
  store i32 %604, ptr %"control value 12.310", align 1
  %605 = load i64, ptr %"control value 12.308", align 1
  store i64 %605, ptr %"control value 12.311", align 1
  br label %loop39

if.else37:                                        ; preds = %loop34
  br label %loop.end35

if.end38:                                         ; preds = %if.end51
  store ptr %bit, ptr %"control value 12.333", align 1
  %606 = load ptr, ptr %"control value 12.333", align 1
  %607 = load i32, ptr %606, align 1
  store i32 %607, ptr %"control value 12.334", align 1
  %608 = load i32, ptr %"control value 12.334", align 1
  %609 = add i32 %608, 1
  store i32 %609, ptr %"control value 12.335", align 1
  %610 = load ptr, ptr %"control value 12.333", align 1
  %611 = load i32, ptr %"control value 12.335", align 1
  store i32 %611, ptr %610, align 1
  br label %loop34

loop39:                                           ; preds = %if.end43, %if.body36
  %612 = load i32, ptr %"control value 12.310", align 1
  %613 = icmp eq i32 %612, 0
  %614 = zext i1 %613 to i8
  store i8 %614, ptr %"control value 12.312", align 1
  %615 = load i8, ptr %"control value 12.312", align 1
  %616 = icmp ne i8 %615, 0
  br i1 %616, label %if.body41, label %if.else42

loop.end40:                                       ; preds = %if.body41
  %617 = load ptr, ptr %"control value 12.307", align 1
  %618 = load i64, ptr %"control value 12.311", align 1
  store i64 %618, ptr %617, align 1
  store ptr %quotient, ptr %"control value 12.315", align 1
  %619 = load ptr, ptr %"control value 12.315", align 1
  %620 = load i64, ptr %619, align 1
  store i64 %620, ptr %"control value 12.316", align 1
  store i32 1, ptr %"control value 12.317", align 1
  %621 = load i32, ptr %"control value 12.317", align 1
  store i32 %621, ptr %"control value 12.318", align 1
  %622 = load i64, ptr %"control value 12.316", align 1
  store i64 %622, ptr %"control value 12.319", align 1
  br label %loop44

if.body41:                                        ; preds = %loop39
  br label %loop.end40

if.else42:                                        ; preds = %loop39
  br label %if.end43

if.end43:                                         ; preds = %if.else42
  %623 = load i64, ptr %"control value 12.311", align 1
  %624 = mul i64 %623, 2
  store i64 %624, ptr %"control value 12.313", align 1
  %625 = load i64, ptr %"control value 12.313", align 1
  store i64 %625, ptr %"control value 12.311", align 1
  %626 = load i32, ptr %"control value 12.310", align 1
  %627 = sub i32 %626, 1
  store i32 %627, ptr %"control value 12.314", align 1
  %628 = load i32, ptr %"control value 12.314", align 1
  store i32 %628, ptr %"control value 12.310", align 1
  br label %loop39

loop44:                                           ; preds = %if.end48, %loop.end40
  %629 = load i32, ptr %"control value 12.318", align 1
  %630 = icmp eq i32 %629, 0
  %631 = zext i1 %630 to i8
  store i8 %631, ptr %"control value 12.320", align 1
  %632 = load i8, ptr %"control value 12.320", align 1
  %633 = icmp ne i8 %632, 0
  br i1 %633, label %if.body46, label %if.else47

loop.end45:                                       ; preds = %if.body46
  %634 = load ptr, ptr %"control value 12.315", align 1
  %635 = load i64, ptr %"control value 12.319", align 1
  store i64 %635, ptr %634, align 1
  %636 = load i64, ptr %remainder, align 1
  store i64 %636, ptr %"control value 12.323", align 1
  %637 = getelementptr i8, ptr %right, i32 8
  %638 = load i64, ptr %637, align 1
  store i64 %638, ptr %"control value 12.324", align 1
  %639 = load i64, ptr %"control value 12.323", align 1
  %640 = load i64, ptr %"control value 12.324", align 1
  %641 = icmp uge i64 %639, %640
  %642 = zext i1 %641 to i8
  store i8 %642, ptr %"control value 12.325", align 1
  %643 = load i8, ptr %"control value 12.325", align 1
  %644 = icmp ne i8 %643, 0
  br i1 %644, label %if.body49, label %if.else50

if.body46:                                        ; preds = %loop44
  br label %loop.end45

if.else47:                                        ; preds = %loop44
  br label %if.end48

if.end48:                                         ; preds = %if.else47
  %645 = load i64, ptr %"control value 12.319", align 1
  %646 = mul i64 %645, 2
  store i64 %646, ptr %"control value 12.321", align 1
  %647 = load i64, ptr %"control value 12.321", align 1
  store i64 %647, ptr %"control value 12.319", align 1
  %648 = load i32, ptr %"control value 12.318", align 1
  %649 = sub i32 %648, 1
  store i32 %649, ptr %"control value 12.322", align 1
  %650 = load i32, ptr %"control value 12.322", align 1
  store i32 %650, ptr %"control value 12.318", align 1
  br label %loop44

if.body49:                                        ; preds = %loop.end45
  store ptr %remainder, ptr %"control value 12.326", align 1
  %651 = load ptr, ptr %"control value 12.326", align 1
  %652 = load i64, ptr %651, align 1
  store i64 %652, ptr %"control value 12.327", align 1
  %653 = getelementptr i8, ptr %right, i32 8
  %654 = load i64, ptr %653, align 1
  store i64 %654, ptr %"control value 12.328", align 1
  %655 = load i64, ptr %"control value 12.327", align 1
  %656 = load i64, ptr %"control value 12.328", align 1
  %657 = sub i64 %655, %656
  store i64 %657, ptr %"control value 12.329", align 1
  %658 = load ptr, ptr %"control value 12.326", align 1
  %659 = load i64, ptr %"control value 12.329", align 1
  store i64 %659, ptr %658, align 1
  store ptr %quotient, ptr %"control value 12.330", align 1
  %660 = load ptr, ptr %"control value 12.330", align 1
  %661 = load i64, ptr %660, align 1
  store i64 %661, ptr %"control value 12.331", align 1
  %662 = load i64, ptr %"control value 12.331", align 1
  %663 = or i64 %662, 1
  store i64 %663, ptr %"control value 12.332", align 1
  %664 = load ptr, ptr %"control value 12.330", align 1
  %665 = load i64, ptr %"control value 12.332", align 1
  store i64 %665, ptr %664, align 1
  br label %if.end51

if.else50:                                        ; preds = %loop.end45
  br label %if.end51

if.end51:                                         ; preds = %if.else50, %if.body49
  br label %if.end38

valid:                                            ; preds = %loop.end35
  %666 = zext i8 %598 to i64
  store i64 %666, ptr %"control value 12.340", align 1
  %667 = load i64, ptr %"control value 12.337", align 1
  %668 = load i64, ptr %"control value 12.340", align 1
  %669 = or i64 %667, %668
  store i64 %669, ptr %"control value 12.341", align 1
  %670 = load ptr, ptr %"control value 12.336", align 1
  %671 = load i64, ptr %"control value 12.341", align 1
  store i64 %671, ptr %670, align 1
  %672 = load i8, ptr %negative, align 1
  store i8 %672, ptr %"control value 12.342", align 1
  %673 = load i32, ptr %exponent, align 1
  store i32 %673, ptr %"control value 12.343", align 1
  %674 = load i64, ptr %quotient, align 1
  store i64 %674, ptr %"control value 12.344", align 1
  store ptr %"control value 12.345", ptr %"control value 12.346", align 1
  store ptr %layout, ptr %"control value 12.347", align 1
  %675 = load ptr, ptr %"control value 12.346", align 1
  store ptr %675, ptr %"control value 12.348", align 1
  %676 = load ptr, ptr %"control value 12.348", align 1
  %677 = getelementptr i8, ptr %676, i32 0
  store ptr %677, ptr %"control value 12.349", align 1
  %678 = load ptr, ptr %"control value 12.347", align 1
  store ptr %678, ptr %"control value 12.350", align 1
  %679 = load ptr, ptr %"control value 12.350", align 1
  %680 = getelementptr i8, ptr %679, i32 0
  store ptr %680, ptr %"control value 12.351", align 1
  %681 = load ptr, ptr %"control value 12.351", align 1
  %682 = load i32, ptr %681, align 1
  store i32 %682, ptr %"control value 12.352", align 1
  %683 = load ptr, ptr %"control value 12.349", align 1
  %684 = load i32, ptr %"control value 12.352", align 1
  store i32 %684, ptr %683, align 1
  %685 = load ptr, ptr %"control value 12.346", align 1
  store ptr %685, ptr %"control value 12.353", align 1
  %686 = load ptr, ptr %"control value 12.353", align 1
  %687 = getelementptr i8, ptr %686, i32 4
  store ptr %687, ptr %"control value 12.354", align 1
  %688 = load ptr, ptr %"control value 12.347", align 1
  store ptr %688, ptr %"control value 12.355", align 1
  %689 = load ptr, ptr %"control value 12.355", align 1
  %690 = getelementptr i8, ptr %689, i32 4
  store ptr %690, ptr %"control value 12.356", align 1
  %691 = load ptr, ptr %"control value 12.356", align 1
  %692 = load i32, ptr %691, align 1
  store i32 %692, ptr %"control value 12.357", align 1
  %693 = load ptr, ptr %"control value 12.354", align 1
  %694 = load i32, ptr %"control value 12.357", align 1
  store i32 %694, ptr %693, align 1
  %695 = load ptr, ptr %"control value 12.346", align 1
  store ptr %695, ptr %"control value 12.358", align 1
  %696 = load ptr, ptr %"control value 12.358", align 1
  %697 = getelementptr i8, ptr %696, i32 8
  store ptr %697, ptr %"control value 12.359", align 1
  %698 = load ptr, ptr %"control value 12.347", align 1
  store ptr %698, ptr %"control value 12.360", align 1
  %699 = load ptr, ptr %"control value 12.360", align 1
  %700 = getelementptr i8, ptr %699, i32 8
  store ptr %700, ptr %"control value 12.361", align 1
  %701 = load ptr, ptr %"control value 12.361", align 1
  %702 = load i64, ptr %701, align 1
  store i64 %702, ptr %"control value 12.362", align 1
  %703 = load ptr, ptr %"control value 12.359", align 1
  %704 = load i64, ptr %"control value 12.362", align 1
  store i64 %704, ptr %703, align 1
  %705 = load ptr, ptr %"control value 12.346", align 1
  store ptr %705, ptr %"control value 12.363", align 1
  %706 = load ptr, ptr %"control value 12.363", align 1
  %707 = getelementptr i8, ptr %706, i32 16
  store ptr %707, ptr %"control value 12.364", align 1
  %708 = load ptr, ptr %"control value 12.347", align 1
  store ptr %708, ptr %"control value 12.365", align 1
  %709 = load ptr, ptr %"control value 12.365", align 1
  %710 = getelementptr i8, ptr %709, i32 16
  store ptr %710, ptr %"control value 12.366", align 1
  %711 = load ptr, ptr %"control value 12.366", align 1
  %712 = load i64, ptr %711, align 1
  store i64 %712, ptr %"control value 12.367", align 1
  %713 = load ptr, ptr %"control value 12.364", align 1
  %714 = load i64, ptr %"control value 12.367", align 1
  store i64 %714, ptr %713, align 1
  store ptr %"control value 12.345", ptr %"control value 12.368", align 1
  %715 = load i8, ptr %"control value 12.342", align 1
  %716 = load i32, ptr %"control value 12.343", align 1
  %717 = load i64, ptr %"control value 12.344", align 1
  %718 = load ptr, ptr %"control value 12.368", align 1
  %719 = call i64 @tower.fn.float_pack(i8 zeroext %715, i32 %716, i64 %717, ptr %718)
  store i64 %719, ptr %"control value 12.369", align 1
  %720 = load i64, ptr %"control value 12.369", align 1
  ret i64 %720

error:                                            ; preds = %loop.end35
  call void @tower_trap(ptr @23, i32 27494)
  unreachable
}

define internal i32 @tower.fn.float_order(i64 %0, i64 %1, ptr %2) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %layout = alloca [24 x i8], align 8
  %left = alloca [24 x i8], align 8
  %right = alloca [24 x i8], align 8
  %mask = alloca i64, align 8
  %x = alloca i64, align 8
  %y = alloca i64, align 8
  %"aggregate value 13.0" = alloca ptr, align 4
  %"control value 13.0" = alloca ptr, align 4
  %"control value 13.1" = alloca [24 x i8], align 8
  %"control value 13.2" = alloca ptr, align 4
  %"control value 13.3" = alloca ptr, align 4
  %"control value 13.4" = alloca ptr, align 4
  %"control value 13.5" = alloca ptr, align 4
  %"control value 13.6" = alloca ptr, align 4
  %"control value 13.7" = alloca ptr, align 4
  %"control value 13.8" = alloca ptr, align 4
  %"control value 13.9" = alloca i32, align 4
  %"control value 13.10" = alloca ptr, align 4
  %"control value 13.11" = alloca ptr, align 4
  %"control value 13.12" = alloca ptr, align 4
  %"control value 13.13" = alloca ptr, align 4
  %"control value 13.14" = alloca i32, align 4
  %"control value 13.15" = alloca ptr, align 4
  %"control value 13.16" = alloca ptr, align 4
  %"control value 13.17" = alloca ptr, align 4
  %"control value 13.18" = alloca ptr, align 4
  %"control value 13.19" = alloca i64, align 8
  %"control value 13.20" = alloca ptr, align 4
  %"control value 13.21" = alloca ptr, align 4
  %"control value 13.22" = alloca ptr, align 4
  %"control value 13.23" = alloca ptr, align 4
  %"control value 13.24" = alloca i64, align 8
  %"control value 13.25" = alloca ptr, align 4
  %"control value 13.26" = alloca ptr, align 4
  %"control value 13.27" = alloca ptr, align 4
  %"control value 13.28" = alloca ptr, align 4
  %"control value 13.29" = alloca ptr, align 4
  %"control value 13.30" = alloca ptr, align 4
  %"control value 13.31" = alloca i32, align 4
  %"control value 13.32" = alloca ptr, align 4
  %"control value 13.33" = alloca ptr, align 4
  %"control value 13.34" = alloca ptr, align 4
  %"control value 13.35" = alloca ptr, align 4
  %"control value 13.36" = alloca i32, align 4
  %"control value 13.37" = alloca ptr, align 4
  %"control value 13.38" = alloca ptr, align 4
  %"control value 13.39" = alloca ptr, align 4
  %"control value 13.40" = alloca ptr, align 4
  %"control value 13.41" = alloca i64, align 8
  %"control value 13.42" = alloca ptr, align 4
  %"control value 13.43" = alloca ptr, align 4
  %"control value 13.44" = alloca ptr, align 4
  %"control value 13.45" = alloca ptr, align 4
  %"control value 13.46" = alloca i64, align 8
  %"control value 13.47" = alloca ptr, align 4
  %"control value 13.48" = alloca [24 x i8], align 8
  %"control value 13.49" = alloca i64, align 8
  %"control value 13.50" = alloca [24 x i8], align 8
  %"control value 13.51" = alloca ptr, align 4
  %"control value 13.52" = alloca ptr, align 4
  %"control value 13.53" = alloca ptr, align 4
  %"control value 13.54" = alloca ptr, align 4
  %"control value 13.55" = alloca ptr, align 4
  %"control value 13.56" = alloca ptr, align 4
  %"control value 13.57" = alloca i32, align 4
  %"control value 13.58" = alloca ptr, align 4
  %"control value 13.59" = alloca ptr, align 4
  %"control value 13.60" = alloca ptr, align 4
  %"control value 13.61" = alloca ptr, align 4
  %"control value 13.62" = alloca i32, align 4
  %"control value 13.63" = alloca ptr, align 4
  %"control value 13.64" = alloca ptr, align 4
  %"control value 13.65" = alloca ptr, align 4
  %"control value 13.66" = alloca ptr, align 4
  %"control value 13.67" = alloca i64, align 8
  %"control value 13.68" = alloca ptr, align 4
  %"control value 13.69" = alloca ptr, align 4
  %"control value 13.70" = alloca ptr, align 4
  %"control value 13.71" = alloca ptr, align 4
  %"control value 13.72" = alloca i64, align 8
  %"control value 13.73" = alloca ptr, align 4
  %"control value 13.74" = alloca ptr, align 4
  %"control value 13.75" = alloca ptr, align 4
  %"control value 13.76" = alloca ptr, align 4
  %"control value 13.77" = alloca ptr, align 4
  %"control value 13.78" = alloca ptr, align 4
  %"control value 13.79" = alloca ptr, align 4
  %"control value 13.80" = alloca ptr, align 4
  %"control value 13.81" = alloca i8, align 1
  %"control value 13.82" = alloca ptr, align 4
  %"control value 13.83" = alloca ptr, align 4
  %"control value 13.84" = alloca ptr, align 4
  %"control value 13.85" = alloca ptr, align 4
  %"control value 13.86" = alloca i32, align 4
  %"control value 13.87" = alloca ptr, align 4
  %"control value 13.88" = alloca ptr, align 4
  %"control value 13.89" = alloca ptr, align 4
  %"control value 13.90" = alloca ptr, align 4
  %"control value 13.91" = alloca i64, align 8
  %"control value 13.92" = alloca ptr, align 4
  %"control value 13.93" = alloca ptr, align 4
  %"control value 13.94" = alloca ptr, align 4
  %"control value 13.95" = alloca ptr, align 4
  %"control value 13.96" = alloca i32, align 4
  %"control value 13.97" = alloca ptr, align 4
  %"control value 13.98" = alloca [24 x i8], align 8
  %"control value 13.99" = alloca i64, align 8
  %"control value 13.100" = alloca [24 x i8], align 8
  %"control value 13.101" = alloca ptr, align 4
  %"control value 13.102" = alloca ptr, align 4
  %"control value 13.103" = alloca ptr, align 4
  %"control value 13.104" = alloca ptr, align 4
  %"control value 13.105" = alloca ptr, align 4
  %"control value 13.106" = alloca ptr, align 4
  %"control value 13.107" = alloca i32, align 4
  %"control value 13.108" = alloca ptr, align 4
  %"control value 13.109" = alloca ptr, align 4
  %"control value 13.110" = alloca ptr, align 4
  %"control value 13.111" = alloca ptr, align 4
  %"control value 13.112" = alloca i32, align 4
  %"control value 13.113" = alloca ptr, align 4
  %"control value 13.114" = alloca ptr, align 4
  %"control value 13.115" = alloca ptr, align 4
  %"control value 13.116" = alloca ptr, align 4
  %"control value 13.117" = alloca i64, align 8
  %"control value 13.118" = alloca ptr, align 4
  %"control value 13.119" = alloca ptr, align 4
  %"control value 13.120" = alloca ptr, align 4
  %"control value 13.121" = alloca ptr, align 4
  %"control value 13.122" = alloca i64, align 8
  %"control value 13.123" = alloca ptr, align 4
  %"control value 13.124" = alloca ptr, align 4
  %"control value 13.125" = alloca ptr, align 4
  %"control value 13.126" = alloca ptr, align 4
  %"control value 13.127" = alloca ptr, align 4
  %"control value 13.128" = alloca ptr, align 4
  %"control value 13.129" = alloca ptr, align 4
  %"control value 13.130" = alloca ptr, align 4
  %"control value 13.131" = alloca i8, align 1
  %"control value 13.132" = alloca ptr, align 4
  %"control value 13.133" = alloca ptr, align 4
  %"control value 13.134" = alloca ptr, align 4
  %"control value 13.135" = alloca ptr, align 4
  %"control value 13.136" = alloca i32, align 4
  %"control value 13.137" = alloca ptr, align 4
  %"control value 13.138" = alloca ptr, align 4
  %"control value 13.139" = alloca ptr, align 4
  %"control value 13.140" = alloca ptr, align 4
  %"control value 13.141" = alloca i64, align 8
  %"control value 13.142" = alloca ptr, align 4
  %"control value 13.143" = alloca ptr, align 4
  %"control value 13.144" = alloca ptr, align 4
  %"control value 13.145" = alloca ptr, align 4
  %"control value 13.146" = alloca i32, align 4
  %"control value 13.147" = alloca i32, align 4
  %"control value 13.148" = alloca i8, align 1
  %"control value 13.149" = alloca i8, align 1
  %"control value 13.150" = alloca i32, align 4
  %"control value 13.151" = alloca i8, align 1
  %"control value 13.152" = alloca i64, align 8
  %"control value 13.153" = alloca i64, align 8
  %"control value 13.154" = alloca i64, align 8
  %"control value 13.155" = alloca i64, align 8
  %"control value 13.156" = alloca i64, align 8
  %"control value 13.157" = alloca i64, align 8
  %"control value 13.158" = alloca i64, align 8
  %"control value 13.159" = alloca i64, align 8
  %"control value 13.160" = alloca i64, align 8
  %"control value 13.161" = alloca i8, align 1
  %"control value 13.162" = alloca i8, align 1
  %"control value 13.163" = alloca i64, align 8
  %"control value 13.164" = alloca i8, align 1
  %"control value 13.165" = alloca i8, align 1
  %"control value 13.166" = alloca i8, align 1
  %"control value 13.167" = alloca i8, align 1
  %"control value 13.168" = alloca i8, align 1
  %"control value 13.169" = alloca i32, align 4
  %"control value 13.170" = alloca i32, align 4
  %"control value 13.171" = alloca i64, align 8
  %"control value 13.172" = alloca i64, align 8
  %"control value 13.173" = alloca i8, align 1
  %"control value 13.174" = alloca i64, align 8
  %"control value 13.175" = alloca i64, align 8
  %"control value 13.176" = alloca i8, align 1
  %"control value 13.177" = alloca i8, align 1
  %"control value 13.178" = alloca i8, align 1
  %"control value 13.179" = alloca i32, align 4
  %"control value 13.180" = alloca i32, align 4
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store ptr %2, ptr %"aggregate value 13.0", align 1
  store ptr %layout, ptr %"control value 13.0", align 1
  %3 = load ptr, ptr %"aggregate value 13.0", align 1
  store ptr %3, ptr %"control value 13.2", align 1
  store ptr %"control value 13.1", ptr %"control value 13.3", align 1
  %4 = load ptr, ptr %"control value 13.2", align 1
  store ptr %4, ptr %"control value 13.4", align 1
  %5 = load ptr, ptr %"control value 13.3", align 1
  store ptr %5, ptr %"control value 13.5", align 1
  %6 = load ptr, ptr %"control value 13.5", align 1
  %7 = getelementptr i8, ptr %6, i32 0
  store ptr %7, ptr %"control value 13.6", align 1
  %8 = load ptr, ptr %"control value 13.4", align 1
  store ptr %8, ptr %"control value 13.7", align 1
  %9 = load ptr, ptr %"control value 13.7", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 13.8", align 1
  %11 = load ptr, ptr %"control value 13.8", align 1
  %12 = load i32, ptr %11, align 1
  store i32 %12, ptr %"control value 13.9", align 1
  %13 = load ptr, ptr %"control value 13.6", align 1
  %14 = load i32, ptr %"control value 13.9", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 13.3", align 1
  store ptr %15, ptr %"control value 13.10", align 1
  %16 = load ptr, ptr %"control value 13.10", align 1
  %17 = getelementptr i8, ptr %16, i32 4
  store ptr %17, ptr %"control value 13.11", align 1
  %18 = load ptr, ptr %"control value 13.4", align 1
  store ptr %18, ptr %"control value 13.12", align 1
  %19 = load ptr, ptr %"control value 13.12", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 13.13", align 1
  %21 = load ptr, ptr %"control value 13.13", align 1
  %22 = load i32, ptr %21, align 1
  store i32 %22, ptr %"control value 13.14", align 1
  %23 = load ptr, ptr %"control value 13.11", align 1
  %24 = load i32, ptr %"control value 13.14", align 1
  store i32 %24, ptr %23, align 1
  %25 = load ptr, ptr %"control value 13.3", align 1
  store ptr %25, ptr %"control value 13.15", align 1
  %26 = load ptr, ptr %"control value 13.15", align 1
  %27 = getelementptr i8, ptr %26, i32 8
  store ptr %27, ptr %"control value 13.16", align 1
  %28 = load ptr, ptr %"control value 13.4", align 1
  store ptr %28, ptr %"control value 13.17", align 1
  %29 = load ptr, ptr %"control value 13.17", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 13.18", align 1
  %31 = load ptr, ptr %"control value 13.18", align 1
  %32 = load i64, ptr %31, align 1
  store i64 %32, ptr %"control value 13.19", align 1
  %33 = load ptr, ptr %"control value 13.16", align 1
  %34 = load i64, ptr %"control value 13.19", align 1
  store i64 %34, ptr %33, align 1
  %35 = load ptr, ptr %"control value 13.3", align 1
  store ptr %35, ptr %"control value 13.20", align 1
  %36 = load ptr, ptr %"control value 13.20", align 1
  %37 = getelementptr i8, ptr %36, i32 16
  store ptr %37, ptr %"control value 13.21", align 1
  %38 = load ptr, ptr %"control value 13.4", align 1
  store ptr %38, ptr %"control value 13.22", align 1
  %39 = load ptr, ptr %"control value 13.22", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 13.23", align 1
  %41 = load ptr, ptr %"control value 13.23", align 1
  %42 = load i64, ptr %41, align 1
  store i64 %42, ptr %"control value 13.24", align 1
  %43 = load ptr, ptr %"control value 13.21", align 1
  %44 = load i64, ptr %"control value 13.24", align 1
  store i64 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 13.0", align 1
  store ptr %45, ptr %"control value 13.25", align 1
  store ptr %"control value 13.1", ptr %"control value 13.26", align 1
  %46 = load ptr, ptr %"control value 13.25", align 1
  store ptr %46, ptr %"control value 13.27", align 1
  %47 = load ptr, ptr %"control value 13.27", align 1
  %48 = getelementptr i8, ptr %47, i32 0
  store ptr %48, ptr %"control value 13.28", align 1
  %49 = load ptr, ptr %"control value 13.26", align 1
  store ptr %49, ptr %"control value 13.29", align 1
  %50 = load ptr, ptr %"control value 13.29", align 1
  %51 = getelementptr i8, ptr %50, i32 0
  store ptr %51, ptr %"control value 13.30", align 1
  %52 = load ptr, ptr %"control value 13.30", align 1
  %53 = load i32, ptr %52, align 1
  store i32 %53, ptr %"control value 13.31", align 1
  %54 = load ptr, ptr %"control value 13.28", align 1
  %55 = load i32, ptr %"control value 13.31", align 1
  store i32 %55, ptr %54, align 1
  %56 = load ptr, ptr %"control value 13.25", align 1
  store ptr %56, ptr %"control value 13.32", align 1
  %57 = load ptr, ptr %"control value 13.32", align 1
  %58 = getelementptr i8, ptr %57, i32 4
  store ptr %58, ptr %"control value 13.33", align 1
  %59 = load ptr, ptr %"control value 13.26", align 1
  store ptr %59, ptr %"control value 13.34", align 1
  %60 = load ptr, ptr %"control value 13.34", align 1
  %61 = getelementptr i8, ptr %60, i32 4
  store ptr %61, ptr %"control value 13.35", align 1
  %62 = load ptr, ptr %"control value 13.35", align 1
  %63 = load i32, ptr %62, align 1
  store i32 %63, ptr %"control value 13.36", align 1
  %64 = load ptr, ptr %"control value 13.33", align 1
  %65 = load i32, ptr %"control value 13.36", align 1
  store i32 %65, ptr %64, align 1
  %66 = load ptr, ptr %"control value 13.25", align 1
  store ptr %66, ptr %"control value 13.37", align 1
  %67 = load ptr, ptr %"control value 13.37", align 1
  %68 = getelementptr i8, ptr %67, i32 8
  store ptr %68, ptr %"control value 13.38", align 1
  %69 = load ptr, ptr %"control value 13.26", align 1
  store ptr %69, ptr %"control value 13.39", align 1
  %70 = load ptr, ptr %"control value 13.39", align 1
  %71 = getelementptr i8, ptr %70, i32 8
  store ptr %71, ptr %"control value 13.40", align 1
  %72 = load ptr, ptr %"control value 13.40", align 1
  %73 = load i64, ptr %72, align 1
  store i64 %73, ptr %"control value 13.41", align 1
  %74 = load ptr, ptr %"control value 13.38", align 1
  %75 = load i64, ptr %"control value 13.41", align 1
  store i64 %75, ptr %74, align 1
  %76 = load ptr, ptr %"control value 13.25", align 1
  store ptr %76, ptr %"control value 13.42", align 1
  %77 = load ptr, ptr %"control value 13.42", align 1
  %78 = getelementptr i8, ptr %77, i32 16
  store ptr %78, ptr %"control value 13.43", align 1
  %79 = load ptr, ptr %"control value 13.26", align 1
  store ptr %79, ptr %"control value 13.44", align 1
  %80 = load ptr, ptr %"control value 13.44", align 1
  %81 = getelementptr i8, ptr %80, i32 16
  store ptr %81, ptr %"control value 13.45", align 1
  %82 = load ptr, ptr %"control value 13.45", align 1
  %83 = load i64, ptr %82, align 1
  store i64 %83, ptr %"control value 13.46", align 1
  %84 = load ptr, ptr %"control value 13.43", align 1
  %85 = load i64, ptr %"control value 13.46", align 1
  store i64 %85, ptr %84, align 1
  store ptr %left, ptr %"control value 13.47", align 1
  %86 = load i64, ptr %a, align 1
  store i64 %86, ptr %"control value 13.49", align 1
  store ptr %"control value 13.50", ptr %"control value 13.51", align 1
  store ptr %layout, ptr %"control value 13.52", align 1
  %87 = load ptr, ptr %"control value 13.51", align 1
  store ptr %87, ptr %"control value 13.53", align 1
  %88 = load ptr, ptr %"control value 13.53", align 1
  %89 = getelementptr i8, ptr %88, i32 0
  store ptr %89, ptr %"control value 13.54", align 1
  %90 = load ptr, ptr %"control value 13.52", align 1
  store ptr %90, ptr %"control value 13.55", align 1
  %91 = load ptr, ptr %"control value 13.55", align 1
  %92 = getelementptr i8, ptr %91, i32 0
  store ptr %92, ptr %"control value 13.56", align 1
  %93 = load ptr, ptr %"control value 13.56", align 1
  %94 = load i32, ptr %93, align 1
  store i32 %94, ptr %"control value 13.57", align 1
  %95 = load ptr, ptr %"control value 13.54", align 1
  %96 = load i32, ptr %"control value 13.57", align 1
  store i32 %96, ptr %95, align 1
  %97 = load ptr, ptr %"control value 13.51", align 1
  store ptr %97, ptr %"control value 13.58", align 1
  %98 = load ptr, ptr %"control value 13.58", align 1
  %99 = getelementptr i8, ptr %98, i32 4
  store ptr %99, ptr %"control value 13.59", align 1
  %100 = load ptr, ptr %"control value 13.52", align 1
  store ptr %100, ptr %"control value 13.60", align 1
  %101 = load ptr, ptr %"control value 13.60", align 1
  %102 = getelementptr i8, ptr %101, i32 4
  store ptr %102, ptr %"control value 13.61", align 1
  %103 = load ptr, ptr %"control value 13.61", align 1
  %104 = load i32, ptr %103, align 1
  store i32 %104, ptr %"control value 13.62", align 1
  %105 = load ptr, ptr %"control value 13.59", align 1
  %106 = load i32, ptr %"control value 13.62", align 1
  store i32 %106, ptr %105, align 1
  %107 = load ptr, ptr %"control value 13.51", align 1
  store ptr %107, ptr %"control value 13.63", align 1
  %108 = load ptr, ptr %"control value 13.63", align 1
  %109 = getelementptr i8, ptr %108, i32 8
  store ptr %109, ptr %"control value 13.64", align 1
  %110 = load ptr, ptr %"control value 13.52", align 1
  store ptr %110, ptr %"control value 13.65", align 1
  %111 = load ptr, ptr %"control value 13.65", align 1
  %112 = getelementptr i8, ptr %111, i32 8
  store ptr %112, ptr %"control value 13.66", align 1
  %113 = load ptr, ptr %"control value 13.66", align 1
  %114 = load i64, ptr %113, align 1
  store i64 %114, ptr %"control value 13.67", align 1
  %115 = load ptr, ptr %"control value 13.64", align 1
  %116 = load i64, ptr %"control value 13.67", align 1
  store i64 %116, ptr %115, align 1
  %117 = load ptr, ptr %"control value 13.51", align 1
  store ptr %117, ptr %"control value 13.68", align 1
  %118 = load ptr, ptr %"control value 13.68", align 1
  %119 = getelementptr i8, ptr %118, i32 16
  store ptr %119, ptr %"control value 13.69", align 1
  %120 = load ptr, ptr %"control value 13.52", align 1
  store ptr %120, ptr %"control value 13.70", align 1
  %121 = load ptr, ptr %"control value 13.70", align 1
  %122 = getelementptr i8, ptr %121, i32 16
  store ptr %122, ptr %"control value 13.71", align 1
  %123 = load ptr, ptr %"control value 13.71", align 1
  %124 = load i64, ptr %123, align 1
  store i64 %124, ptr %"control value 13.72", align 1
  %125 = load ptr, ptr %"control value 13.69", align 1
  %126 = load i64, ptr %"control value 13.72", align 1
  store i64 %126, ptr %125, align 1
  store ptr %"control value 13.50", ptr %"control value 13.73", align 1
  store ptr %"control value 13.48", ptr %"control value 13.74", align 1
  %127 = load i64, ptr %"control value 13.49", align 1
  %128 = load ptr, ptr %"control value 13.73", align 1
  %129 = load ptr, ptr %"control value 13.74", align 1
  call void @tower.fn.float_unpack(i64 %127, ptr %128, ptr %129)
  %130 = load ptr, ptr %"control value 13.47", align 1
  store ptr %130, ptr %"control value 13.75", align 1
  store ptr %"control value 13.48", ptr %"control value 13.76", align 1
  %131 = load ptr, ptr %"control value 13.75", align 1
  store ptr %131, ptr %"control value 13.77", align 1
  %132 = load ptr, ptr %"control value 13.77", align 1
  %133 = getelementptr i8, ptr %132, i32 0
  store ptr %133, ptr %"control value 13.78", align 1
  %134 = load ptr, ptr %"control value 13.76", align 1
  store ptr %134, ptr %"control value 13.79", align 1
  %135 = load ptr, ptr %"control value 13.79", align 1
  %136 = getelementptr i8, ptr %135, i32 0
  store ptr %136, ptr %"control value 13.80", align 1
  %137 = load ptr, ptr %"control value 13.80", align 1
  %138 = load i8, ptr %137, align 1
  store i8 %138, ptr %"control value 13.81", align 1
  %139 = load ptr, ptr %"control value 13.78", align 1
  %140 = load i8, ptr %"control value 13.81", align 1
  store i8 %140, ptr %139, align 1
  %141 = load ptr, ptr %"control value 13.75", align 1
  store ptr %141, ptr %"control value 13.82", align 1
  %142 = load ptr, ptr %"control value 13.82", align 1
  %143 = getelementptr i8, ptr %142, i32 4
  store ptr %143, ptr %"control value 13.83", align 1
  %144 = load ptr, ptr %"control value 13.76", align 1
  store ptr %144, ptr %"control value 13.84", align 1
  %145 = load ptr, ptr %"control value 13.84", align 1
  %146 = getelementptr i8, ptr %145, i32 4
  store ptr %146, ptr %"control value 13.85", align 1
  %147 = load ptr, ptr %"control value 13.85", align 1
  %148 = load i32, ptr %147, align 1
  store i32 %148, ptr %"control value 13.86", align 1
  %149 = load ptr, ptr %"control value 13.83", align 1
  %150 = load i32, ptr %"control value 13.86", align 1
  store i32 %150, ptr %149, align 1
  %151 = load ptr, ptr %"control value 13.75", align 1
  store ptr %151, ptr %"control value 13.87", align 1
  %152 = load ptr, ptr %"control value 13.87", align 1
  %153 = getelementptr i8, ptr %152, i32 8
  store ptr %153, ptr %"control value 13.88", align 1
  %154 = load ptr, ptr %"control value 13.76", align 1
  store ptr %154, ptr %"control value 13.89", align 1
  %155 = load ptr, ptr %"control value 13.89", align 1
  %156 = getelementptr i8, ptr %155, i32 8
  store ptr %156, ptr %"control value 13.90", align 1
  %157 = load ptr, ptr %"control value 13.90", align 1
  %158 = load i64, ptr %157, align 1
  store i64 %158, ptr %"control value 13.91", align 1
  %159 = load ptr, ptr %"control value 13.88", align 1
  %160 = load i64, ptr %"control value 13.91", align 1
  store i64 %160, ptr %159, align 1
  %161 = load ptr, ptr %"control value 13.75", align 1
  store ptr %161, ptr %"control value 13.92", align 1
  %162 = load ptr, ptr %"control value 13.92", align 1
  %163 = getelementptr i8, ptr %162, i32 16
  store ptr %163, ptr %"control value 13.93", align 1
  %164 = load ptr, ptr %"control value 13.76", align 1
  store ptr %164, ptr %"control value 13.94", align 1
  %165 = load ptr, ptr %"control value 13.94", align 1
  %166 = getelementptr i8, ptr %165, i32 16
  store ptr %166, ptr %"control value 13.95", align 1
  %167 = load ptr, ptr %"control value 13.95", align 1
  %168 = load i32, ptr %167, align 1
  store i32 %168, ptr %"control value 13.96", align 1
  %169 = load ptr, ptr %"control value 13.93", align 1
  %170 = load i32, ptr %"control value 13.96", align 1
  store i32 %170, ptr %169, align 1
  store ptr %right, ptr %"control value 13.97", align 1
  %171 = load i64, ptr %b, align 1
  store i64 %171, ptr %"control value 13.99", align 1
  store ptr %"control value 13.100", ptr %"control value 13.101", align 1
  store ptr %layout, ptr %"control value 13.102", align 1
  %172 = load ptr, ptr %"control value 13.101", align 1
  store ptr %172, ptr %"control value 13.103", align 1
  %173 = load ptr, ptr %"control value 13.103", align 1
  %174 = getelementptr i8, ptr %173, i32 0
  store ptr %174, ptr %"control value 13.104", align 1
  %175 = load ptr, ptr %"control value 13.102", align 1
  store ptr %175, ptr %"control value 13.105", align 1
  %176 = load ptr, ptr %"control value 13.105", align 1
  %177 = getelementptr i8, ptr %176, i32 0
  store ptr %177, ptr %"control value 13.106", align 1
  %178 = load ptr, ptr %"control value 13.106", align 1
  %179 = load i32, ptr %178, align 1
  store i32 %179, ptr %"control value 13.107", align 1
  %180 = load ptr, ptr %"control value 13.104", align 1
  %181 = load i32, ptr %"control value 13.107", align 1
  store i32 %181, ptr %180, align 1
  %182 = load ptr, ptr %"control value 13.101", align 1
  store ptr %182, ptr %"control value 13.108", align 1
  %183 = load ptr, ptr %"control value 13.108", align 1
  %184 = getelementptr i8, ptr %183, i32 4
  store ptr %184, ptr %"control value 13.109", align 1
  %185 = load ptr, ptr %"control value 13.102", align 1
  store ptr %185, ptr %"control value 13.110", align 1
  %186 = load ptr, ptr %"control value 13.110", align 1
  %187 = getelementptr i8, ptr %186, i32 4
  store ptr %187, ptr %"control value 13.111", align 1
  %188 = load ptr, ptr %"control value 13.111", align 1
  %189 = load i32, ptr %188, align 1
  store i32 %189, ptr %"control value 13.112", align 1
  %190 = load ptr, ptr %"control value 13.109", align 1
  %191 = load i32, ptr %"control value 13.112", align 1
  store i32 %191, ptr %190, align 1
  %192 = load ptr, ptr %"control value 13.101", align 1
  store ptr %192, ptr %"control value 13.113", align 1
  %193 = load ptr, ptr %"control value 13.113", align 1
  %194 = getelementptr i8, ptr %193, i32 8
  store ptr %194, ptr %"control value 13.114", align 1
  %195 = load ptr, ptr %"control value 13.102", align 1
  store ptr %195, ptr %"control value 13.115", align 1
  %196 = load ptr, ptr %"control value 13.115", align 1
  %197 = getelementptr i8, ptr %196, i32 8
  store ptr %197, ptr %"control value 13.116", align 1
  %198 = load ptr, ptr %"control value 13.116", align 1
  %199 = load i64, ptr %198, align 1
  store i64 %199, ptr %"control value 13.117", align 1
  %200 = load ptr, ptr %"control value 13.114", align 1
  %201 = load i64, ptr %"control value 13.117", align 1
  store i64 %201, ptr %200, align 1
  %202 = load ptr, ptr %"control value 13.101", align 1
  store ptr %202, ptr %"control value 13.118", align 1
  %203 = load ptr, ptr %"control value 13.118", align 1
  %204 = getelementptr i8, ptr %203, i32 16
  store ptr %204, ptr %"control value 13.119", align 1
  %205 = load ptr, ptr %"control value 13.102", align 1
  store ptr %205, ptr %"control value 13.120", align 1
  %206 = load ptr, ptr %"control value 13.120", align 1
  %207 = getelementptr i8, ptr %206, i32 16
  store ptr %207, ptr %"control value 13.121", align 1
  %208 = load ptr, ptr %"control value 13.121", align 1
  %209 = load i64, ptr %208, align 1
  store i64 %209, ptr %"control value 13.122", align 1
  %210 = load ptr, ptr %"control value 13.119", align 1
  %211 = load i64, ptr %"control value 13.122", align 1
  store i64 %211, ptr %210, align 1
  store ptr %"control value 13.100", ptr %"control value 13.123", align 1
  store ptr %"control value 13.98", ptr %"control value 13.124", align 1
  %212 = load i64, ptr %"control value 13.99", align 1
  %213 = load ptr, ptr %"control value 13.123", align 1
  %214 = load ptr, ptr %"control value 13.124", align 1
  call void @tower.fn.float_unpack(i64 %212, ptr %213, ptr %214)
  %215 = load ptr, ptr %"control value 13.97", align 1
  store ptr %215, ptr %"control value 13.125", align 1
  store ptr %"control value 13.98", ptr %"control value 13.126", align 1
  %216 = load ptr, ptr %"control value 13.125", align 1
  store ptr %216, ptr %"control value 13.127", align 1
  %217 = load ptr, ptr %"control value 13.127", align 1
  %218 = getelementptr i8, ptr %217, i32 0
  store ptr %218, ptr %"control value 13.128", align 1
  %219 = load ptr, ptr %"control value 13.126", align 1
  store ptr %219, ptr %"control value 13.129", align 1
  %220 = load ptr, ptr %"control value 13.129", align 1
  %221 = getelementptr i8, ptr %220, i32 0
  store ptr %221, ptr %"control value 13.130", align 1
  %222 = load ptr, ptr %"control value 13.130", align 1
  %223 = load i8, ptr %222, align 1
  store i8 %223, ptr %"control value 13.131", align 1
  %224 = load ptr, ptr %"control value 13.128", align 1
  %225 = load i8, ptr %"control value 13.131", align 1
  store i8 %225, ptr %224, align 1
  %226 = load ptr, ptr %"control value 13.125", align 1
  store ptr %226, ptr %"control value 13.132", align 1
  %227 = load ptr, ptr %"control value 13.132", align 1
  %228 = getelementptr i8, ptr %227, i32 4
  store ptr %228, ptr %"control value 13.133", align 1
  %229 = load ptr, ptr %"control value 13.126", align 1
  store ptr %229, ptr %"control value 13.134", align 1
  %230 = load ptr, ptr %"control value 13.134", align 1
  %231 = getelementptr i8, ptr %230, i32 4
  store ptr %231, ptr %"control value 13.135", align 1
  %232 = load ptr, ptr %"control value 13.135", align 1
  %233 = load i32, ptr %232, align 1
  store i32 %233, ptr %"control value 13.136", align 1
  %234 = load ptr, ptr %"control value 13.133", align 1
  %235 = load i32, ptr %"control value 13.136", align 1
  store i32 %235, ptr %234, align 1
  %236 = load ptr, ptr %"control value 13.125", align 1
  store ptr %236, ptr %"control value 13.137", align 1
  %237 = load ptr, ptr %"control value 13.137", align 1
  %238 = getelementptr i8, ptr %237, i32 8
  store ptr %238, ptr %"control value 13.138", align 1
  %239 = load ptr, ptr %"control value 13.126", align 1
  store ptr %239, ptr %"control value 13.139", align 1
  %240 = load ptr, ptr %"control value 13.139", align 1
  %241 = getelementptr i8, ptr %240, i32 8
  store ptr %241, ptr %"control value 13.140", align 1
  %242 = load ptr, ptr %"control value 13.140", align 1
  %243 = load i64, ptr %242, align 1
  store i64 %243, ptr %"control value 13.141", align 1
  %244 = load ptr, ptr %"control value 13.138", align 1
  %245 = load i64, ptr %"control value 13.141", align 1
  store i64 %245, ptr %244, align 1
  %246 = load ptr, ptr %"control value 13.125", align 1
  store ptr %246, ptr %"control value 13.142", align 1
  %247 = load ptr, ptr %"control value 13.142", align 1
  %248 = getelementptr i8, ptr %247, i32 16
  store ptr %248, ptr %"control value 13.143", align 1
  %249 = load ptr, ptr %"control value 13.126", align 1
  store ptr %249, ptr %"control value 13.144", align 1
  %250 = load ptr, ptr %"control value 13.144", align 1
  %251 = getelementptr i8, ptr %250, i32 16
  store ptr %251, ptr %"control value 13.145", align 1
  %252 = load ptr, ptr %"control value 13.145", align 1
  %253 = load i32, ptr %252, align 1
  store i32 %253, ptr %"control value 13.146", align 1
  %254 = load ptr, ptr %"control value 13.143", align 1
  %255 = load i32, ptr %"control value 13.146", align 1
  store i32 %255, ptr %254, align 1
  %256 = getelementptr i8, ptr %left, i32 4
  %257 = load i32, ptr %256, align 1
  store i32 %257, ptr %"control value 13.147", align 1
  %258 = load i32, ptr %"control value 13.147", align 1
  %259 = icmp eq i32 %258, 3
  %260 = zext i1 %259 to i8
  store i8 %260, ptr %"control value 13.148", align 1
  %261 = load i8, ptr %"control value 13.148", align 1
  store i8 %261, ptr %"control value 13.149", align 1
  %262 = load i8, ptr %"control value 13.148", align 1
  %263 = icmp ne i8 %262, 0
  br i1 %263, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %264 = getelementptr i8, ptr %right, i32 4
  %265 = load i32, ptr %264, align 1
  store i32 %265, ptr %"control value 13.150", align 1
  %266 = load i32, ptr %"control value 13.150", align 1
  %267 = icmp eq i32 %266, 3
  %268 = zext i1 %267 to i8
  store i8 %268, ptr %"control value 13.151", align 1
  %269 = load i8, ptr %"control value 13.151", align 1
  store i8 %269, ptr %"control value 13.149", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %270 = load i8, ptr %"control value 13.149", align 1
  %271 = icmp ne i8 %270, 0
  br i1 %271, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  ret i32 2

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %272 = getelementptr i8, ptr %layout, i32 8
  %273 = load i64, ptr %272, align 1
  store i64 %273, ptr %"control value 13.152", align 1
  %274 = load i64, ptr %"control value 13.152", align 1
  %275 = sub i64 %274, 1
  store i64 %275, ptr %"control value 13.153", align 1
  %276 = load i64, ptr %"control value 13.153", align 1
  store i64 %276, ptr %mask, align 1
  %277 = load i64, ptr %a, align 1
  store i64 %277, ptr %"control value 13.154", align 1
  %278 = load i64, ptr %mask, align 1
  store i64 %278, ptr %"control value 13.155", align 1
  %279 = load i64, ptr %"control value 13.154", align 1
  %280 = load i64, ptr %"control value 13.155", align 1
  %281 = and i64 %279, %280
  store i64 %281, ptr %"control value 13.156", align 1
  %282 = load i64, ptr %"control value 13.156", align 1
  store i64 %282, ptr %x, align 1
  %283 = load i64, ptr %b, align 1
  store i64 %283, ptr %"control value 13.157", align 1
  %284 = load i64, ptr %mask, align 1
  store i64 %284, ptr %"control value 13.158", align 1
  %285 = load i64, ptr %"control value 13.157", align 1
  %286 = load i64, ptr %"control value 13.158", align 1
  %287 = and i64 %285, %286
  store i64 %287, ptr %"control value 13.159", align 1
  %288 = load i64, ptr %"control value 13.159", align 1
  store i64 %288, ptr %y, align 1
  %289 = load i64, ptr %x, align 1
  store i64 %289, ptr %"control value 13.160", align 1
  %290 = load i64, ptr %"control value 13.160", align 1
  %291 = icmp eq i64 %290, 0
  %292 = zext i1 %291 to i8
  store i8 %292, ptr %"control value 13.161", align 1
  %293 = load i8, ptr %"control value 13.161", align 1
  store i8 %293, ptr %"control value 13.162", align 1
  %294 = load i8, ptr %"control value 13.161", align 1
  %295 = icmp ne i8 %294, 0
  br i1 %295, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %296 = load i64, ptr %y, align 1
  store i64 %296, ptr %"control value 13.163", align 1
  %297 = load i64, ptr %"control value 13.163", align 1
  %298 = icmp eq i64 %297, 0
  %299 = zext i1 %298 to i8
  store i8 %299, ptr %"control value 13.164", align 1
  %300 = load i8, ptr %"control value 13.164", align 1
  store i8 %300, ptr %"control value 13.162", align 1
  br label %if.end6

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5, %if.body4
  %301 = load i8, ptr %"control value 13.162", align 1
  %302 = icmp ne i8 %301, 0
  br i1 %302, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  ret i32 0

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %303 = getelementptr i8, ptr %left, i32 0
  %304 = load i8, ptr %303, align 1
  store i8 %304, ptr %"control value 13.165", align 1
  %305 = getelementptr i8, ptr %right, i32 0
  %306 = load i8, ptr %305, align 1
  store i8 %306, ptr %"control value 13.166", align 1
  %307 = load i8, ptr %"control value 13.165", align 1
  %308 = load i8, ptr %"control value 13.166", align 1
  %309 = icmp ne i8 %307, %308
  %310 = zext i1 %309 to i8
  store i8 %310, ptr %"control value 13.167", align 1
  %311 = load i8, ptr %"control value 13.167", align 1
  %312 = icmp ne i8 %311, 0
  br i1 %312, label %if.body10, label %if.else11

if.body10:                                        ; preds = %if.end9
  %313 = getelementptr i8, ptr %left, i32 0
  %314 = load i8, ptr %313, align 1
  store i8 %314, ptr %"control value 13.168", align 1
  store i32 0, ptr %"control value 13.169", align 1
  %315 = load i32, ptr %"control value 13.169", align 1
  %316 = sext i32 %315 to i64
  %317 = icmp sge i64 %316, -2147483648
  %318 = icmp sle i64 %316, 2147483647
  %319 = and i1 %317, %318
  br i1 %319, label %valid, label %error

if.else11:                                        ; preds = %if.end9
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %320 = load i64, ptr %x, align 1
  store i64 %320, ptr %"control value 13.171", align 1
  %321 = load i64, ptr %y, align 1
  store i64 %321, ptr %"control value 13.172", align 1
  %322 = load i64, ptr %"control value 13.171", align 1
  %323 = load i64, ptr %"control value 13.172", align 1
  %324 = icmp eq i64 %322, %323
  %325 = zext i1 %324 to i8
  store i8 %325, ptr %"control value 13.173", align 1
  %326 = load i8, ptr %"control value 13.173", align 1
  %327 = icmp ne i8 %326, 0
  br i1 %327, label %if.body16, label %if.else17

valid:                                            ; preds = %if.body10
  store i32 %315, ptr %"control value 13.170", align 1
  %328 = load i8, ptr %"control value 13.168", align 1
  %329 = icmp ne i8 %328, 0
  br i1 %329, label %if.body13, label %if.else14

error:                                            ; preds = %if.body10
  call void @tower_trap(ptr @24, i32 29192)
  unreachable

if.body13:                                        ; preds = %valid
  store i32 -1, ptr %"control value 13.170", align 1
  br label %if.end15

if.else14:                                        ; preds = %valid
  store i32 1, ptr %"control value 13.170", align 1
  br label %if.end15

if.end15:                                         ; preds = %if.else14, %if.body13
  %330 = load i32, ptr %"control value 13.170", align 1
  ret i32 %330

if.body16:                                        ; preds = %if.end12
  ret i32 0

if.else17:                                        ; preds = %if.end12
  br label %if.end18

if.end18:                                         ; preds = %if.else17
  %331 = load i64, ptr %x, align 1
  store i64 %331, ptr %"control value 13.174", align 1
  %332 = load i64, ptr %y, align 1
  store i64 %332, ptr %"control value 13.175", align 1
  %333 = load i64, ptr %"control value 13.174", align 1
  %334 = load i64, ptr %"control value 13.175", align 1
  %335 = icmp ult i64 %333, %334
  %336 = zext i1 %335 to i8
  store i8 %336, ptr %"control value 13.176", align 1
  %337 = getelementptr i8, ptr %left, i32 0
  %338 = load i8, ptr %337, align 1
  store i8 %338, ptr %"control value 13.177", align 1
  %339 = load i8, ptr %"control value 13.176", align 1
  %340 = load i8, ptr %"control value 13.177", align 1
  %341 = icmp ne i8 %339, %340
  %342 = zext i1 %341 to i8
  store i8 %342, ptr %"control value 13.178", align 1
  store i32 0, ptr %"control value 13.179", align 1
  %343 = load i32, ptr %"control value 13.179", align 1
  %344 = sext i32 %343 to i64
  %345 = icmp sge i64 %344, -2147483648
  %346 = icmp sle i64 %344, 2147483647
  %347 = and i1 %345, %346
  br i1 %347, label %valid19, label %error20

valid19:                                          ; preds = %if.end18
  store i32 %343, ptr %"control value 13.180", align 1
  %348 = load i8, ptr %"control value 13.178", align 1
  %349 = icmp ne i8 %348, 0
  br i1 %349, label %if.body21, label %if.else22

error20:                                          ; preds = %if.end18
  call void @tower_trap(ptr @25, i32 28833)
  unreachable

if.body21:                                        ; preds = %valid19
  store i32 -1, ptr %"control value 13.180", align 1
  br label %if.end23

if.else22:                                        ; preds = %valid19
  store i32 1, ptr %"control value 13.180", align 1
  br label %if.end23

if.end23:                                         ; preds = %if.else22, %if.body21
  %350 = load i32, ptr %"control value 13.180", align 1
  ret i32 %350
}

define internal i64 @tower.fn.tower_float_binary(i64 %0, i64 %1, i32 %2, i32 %3) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %operation = alloca i32, align 4
  %width = alloca i32, align 4
  %layout = alloca [24 x i8], align 8
  %op = alloca i32, align 4
  %order = alloca i32, align 4
  %"control value 14.0" = alloca ptr, align 4
  %"control value 14.1" = alloca [24 x i8], align 8
  %"control value 14.2" = alloca i32, align 4
  %"control value 14.3" = alloca ptr, align 4
  %"control value 14.4" = alloca ptr, align 4
  %"control value 14.5" = alloca ptr, align 4
  %"control value 14.6" = alloca ptr, align 4
  %"control value 14.7" = alloca ptr, align 4
  %"control value 14.8" = alloca ptr, align 4
  %"control value 14.9" = alloca ptr, align 4
  %"control value 14.10" = alloca i32, align 4
  %"control value 14.11" = alloca ptr, align 4
  %"control value 14.12" = alloca ptr, align 4
  %"control value 14.13" = alloca ptr, align 4
  %"control value 14.14" = alloca ptr, align 4
  %"control value 14.15" = alloca i32, align 4
  %"control value 14.16" = alloca ptr, align 4
  %"control value 14.17" = alloca ptr, align 4
  %"control value 14.18" = alloca ptr, align 4
  %"control value 14.19" = alloca ptr, align 4
  %"control value 14.20" = alloca i64, align 8
  %"control value 14.21" = alloca ptr, align 4
  %"control value 14.22" = alloca ptr, align 4
  %"control value 14.23" = alloca ptr, align 4
  %"control value 14.24" = alloca ptr, align 4
  %"control value 14.25" = alloca i64, align 8
  %"control value 14.26" = alloca i32, align 4
  %"control value 14.27" = alloca i32, align 4
  %"control value 14.28" = alloca i32, align 4
  %"control value 14.29" = alloca i8, align 1
  %"control value 14.30" = alloca i64, align 8
  %"control value 14.31" = alloca i64, align 8
  %"control value 14.32" = alloca [24 x i8], align 8
  %"control value 14.33" = alloca ptr, align 4
  %"control value 14.34" = alloca ptr, align 4
  %"control value 14.35" = alloca ptr, align 4
  %"control value 14.36" = alloca ptr, align 4
  %"control value 14.37" = alloca ptr, align 4
  %"control value 14.38" = alloca ptr, align 4
  %"control value 14.39" = alloca i32, align 4
  %"control value 14.40" = alloca ptr, align 4
  %"control value 14.41" = alloca ptr, align 4
  %"control value 14.42" = alloca ptr, align 4
  %"control value 14.43" = alloca ptr, align 4
  %"control value 14.44" = alloca i32, align 4
  %"control value 14.45" = alloca ptr, align 4
  %"control value 14.46" = alloca ptr, align 4
  %"control value 14.47" = alloca ptr, align 4
  %"control value 14.48" = alloca ptr, align 4
  %"control value 14.49" = alloca i64, align 8
  %"control value 14.50" = alloca ptr, align 4
  %"control value 14.51" = alloca ptr, align 4
  %"control value 14.52" = alloca ptr, align 4
  %"control value 14.53" = alloca ptr, align 4
  %"control value 14.54" = alloca i64, align 8
  %"control value 14.55" = alloca ptr, align 4
  %"control value 14.56" = alloca i64, align 8
  %"control value 14.57" = alloca i32, align 4
  %"control value 14.58" = alloca i8, align 1
  %"control value 14.59" = alloca i64, align 8
  %"control value 14.60" = alloca i64, align 8
  %"control value 14.61" = alloca i64, align 8
  %"control value 14.62" = alloca i64, align 8
  %"control value 14.63" = alloca [24 x i8], align 8
  %"control value 14.64" = alloca ptr, align 4
  %"control value 14.65" = alloca ptr, align 4
  %"control value 14.66" = alloca ptr, align 4
  %"control value 14.67" = alloca ptr, align 4
  %"control value 14.68" = alloca ptr, align 4
  %"control value 14.69" = alloca ptr, align 4
  %"control value 14.70" = alloca i32, align 4
  %"control value 14.71" = alloca ptr, align 4
  %"control value 14.72" = alloca ptr, align 4
  %"control value 14.73" = alloca ptr, align 4
  %"control value 14.74" = alloca ptr, align 4
  %"control value 14.75" = alloca i32, align 4
  %"control value 14.76" = alloca ptr, align 4
  %"control value 14.77" = alloca ptr, align 4
  %"control value 14.78" = alloca ptr, align 4
  %"control value 14.79" = alloca ptr, align 4
  %"control value 14.80" = alloca i64, align 8
  %"control value 14.81" = alloca ptr, align 4
  %"control value 14.82" = alloca ptr, align 4
  %"control value 14.83" = alloca ptr, align 4
  %"control value 14.84" = alloca ptr, align 4
  %"control value 14.85" = alloca i64, align 8
  %"control value 14.86" = alloca ptr, align 4
  %"control value 14.87" = alloca i64, align 8
  %"control value 14.88" = alloca i32, align 4
  %"control value 14.89" = alloca i8, align 1
  %"control value 14.90" = alloca i64, align 8
  %"control value 14.91" = alloca i64, align 8
  %"control value 14.92" = alloca [24 x i8], align 8
  %"control value 14.93" = alloca ptr, align 4
  %"control value 14.94" = alloca ptr, align 4
  %"control value 14.95" = alloca ptr, align 4
  %"control value 14.96" = alloca ptr, align 4
  %"control value 14.97" = alloca ptr, align 4
  %"control value 14.98" = alloca ptr, align 4
  %"control value 14.99" = alloca i32, align 4
  %"control value 14.100" = alloca ptr, align 4
  %"control value 14.101" = alloca ptr, align 4
  %"control value 14.102" = alloca ptr, align 4
  %"control value 14.103" = alloca ptr, align 4
  %"control value 14.104" = alloca i32, align 4
  %"control value 14.105" = alloca ptr, align 4
  %"control value 14.106" = alloca ptr, align 4
  %"control value 14.107" = alloca ptr, align 4
  %"control value 14.108" = alloca ptr, align 4
  %"control value 14.109" = alloca i64, align 8
  %"control value 14.110" = alloca ptr, align 4
  %"control value 14.111" = alloca ptr, align 4
  %"control value 14.112" = alloca ptr, align 4
  %"control value 14.113" = alloca ptr, align 4
  %"control value 14.114" = alloca i64, align 8
  %"control value 14.115" = alloca ptr, align 4
  %"control value 14.116" = alloca i64, align 8
  %"control value 14.117" = alloca i32, align 4
  %"control value 14.118" = alloca i8, align 1
  %"control value 14.119" = alloca i64, align 8
  %"control value 14.120" = alloca i64, align 8
  %"control value 14.121" = alloca [24 x i8], align 8
  %"control value 14.122" = alloca ptr, align 4
  %"control value 14.123" = alloca ptr, align 4
  %"control value 14.124" = alloca ptr, align 4
  %"control value 14.125" = alloca ptr, align 4
  %"control value 14.126" = alloca ptr, align 4
  %"control value 14.127" = alloca ptr, align 4
  %"control value 14.128" = alloca i32, align 4
  %"control value 14.129" = alloca ptr, align 4
  %"control value 14.130" = alloca ptr, align 4
  %"control value 14.131" = alloca ptr, align 4
  %"control value 14.132" = alloca ptr, align 4
  %"control value 14.133" = alloca i32, align 4
  %"control value 14.134" = alloca ptr, align 4
  %"control value 14.135" = alloca ptr, align 4
  %"control value 14.136" = alloca ptr, align 4
  %"control value 14.137" = alloca ptr, align 4
  %"control value 14.138" = alloca i64, align 8
  %"control value 14.139" = alloca ptr, align 4
  %"control value 14.140" = alloca ptr, align 4
  %"control value 14.141" = alloca ptr, align 4
  %"control value 14.142" = alloca ptr, align 4
  %"control value 14.143" = alloca i64, align 8
  %"control value 14.144" = alloca ptr, align 4
  %"control value 14.145" = alloca i64, align 8
  %"control value 14.146" = alloca i64, align 8
  %"control value 14.147" = alloca i64, align 8
  %"control value 14.148" = alloca [24 x i8], align 8
  %"control value 14.149" = alloca ptr, align 4
  %"control value 14.150" = alloca ptr, align 4
  %"control value 14.151" = alloca ptr, align 4
  %"control value 14.152" = alloca ptr, align 4
  %"control value 14.153" = alloca ptr, align 4
  %"control value 14.154" = alloca ptr, align 4
  %"control value 14.155" = alloca i32, align 4
  %"control value 14.156" = alloca ptr, align 4
  %"control value 14.157" = alloca ptr, align 4
  %"control value 14.158" = alloca ptr, align 4
  %"control value 14.159" = alloca ptr, align 4
  %"control value 14.160" = alloca i32, align 4
  %"control value 14.161" = alloca ptr, align 4
  %"control value 14.162" = alloca ptr, align 4
  %"control value 14.163" = alloca ptr, align 4
  %"control value 14.164" = alloca ptr, align 4
  %"control value 14.165" = alloca i64, align 8
  %"control value 14.166" = alloca ptr, align 4
  %"control value 14.167" = alloca ptr, align 4
  %"control value 14.168" = alloca ptr, align 4
  %"control value 14.169" = alloca ptr, align 4
  %"control value 14.170" = alloca i64, align 8
  %"control value 14.171" = alloca ptr, align 4
  %"control value 14.172" = alloca i32, align 4
  %"control value 14.173" = alloca i32, align 4
  %"control value 14.174" = alloca i8, align 1
  %"control value 14.175" = alloca i32, align 4
  %"control value 14.176" = alloca i8, align 1
  %"control value 14.177" = alloca i64, align 8
  %"control value 14.178" = alloca i32, align 4
  %"control value 14.179" = alloca i8, align 1
  %"control value 14.180" = alloca i32, align 4
  %"control value 14.181" = alloca i8, align 1
  %"control value 14.182" = alloca i64, align 8
  %"control value 14.183" = alloca i32, align 4
  %"control value 14.184" = alloca i8, align 1
  %"control value 14.185" = alloca i32, align 4
  %"control value 14.186" = alloca i8, align 1
  %"control value 14.187" = alloca i64, align 8
  %"control value 14.188" = alloca i32, align 4
  %"control value 14.189" = alloca i8, align 1
  %"control value 14.190" = alloca i32, align 4
  %"control value 14.191" = alloca i8, align 1
  %"control value 14.192" = alloca i8, align 1
  %"control value 14.193" = alloca i32, align 4
  %"control value 14.194" = alloca i8, align 1
  %"control value 14.195" = alloca i64, align 8
  %"control value 14.196" = alloca i32, align 4
  %"control value 14.197" = alloca i8, align 1
  %"control value 14.198" = alloca i32, align 4
  %"control value 14.199" = alloca i8, align 1
  %"control value 14.200" = alloca i64, align 8
  %"control value 14.201" = alloca i32, align 4
  %"control value 14.202" = alloca i8, align 1
  %"control value 14.203" = alloca i32, align 4
  %"control value 14.204" = alloca i8, align 1
  %"control value 14.205" = alloca i8, align 1
  %"control value 14.206" = alloca i32, align 4
  %"control value 14.207" = alloca i8, align 1
  %"control value 14.208" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store i32 %2, ptr %operation, align 1
  store i32 %3, ptr %width, align 1
  store ptr %layout, ptr %"control value 14.0", align 1
  %4 = load i32, ptr %width, align 1
  store i32 %4, ptr %"control value 14.2", align 1
  store ptr %"control value 14.1", ptr %"control value 14.3", align 1
  %5 = load i32, ptr %"control value 14.2", align 1
  %6 = load ptr, ptr %"control value 14.3", align 1
  call void @tower.fn.float_layout(i32 %5, ptr %6)
  %7 = load ptr, ptr %"control value 14.0", align 1
  store ptr %7, ptr %"control value 14.4", align 1
  store ptr %"control value 14.1", ptr %"control value 14.5", align 1
  %8 = load ptr, ptr %"control value 14.4", align 1
  store ptr %8, ptr %"control value 14.6", align 1
  %9 = load ptr, ptr %"control value 14.6", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 14.7", align 1
  %11 = load ptr, ptr %"control value 14.5", align 1
  store ptr %11, ptr %"control value 14.8", align 1
  %12 = load ptr, ptr %"control value 14.8", align 1
  %13 = getelementptr i8, ptr %12, i32 0
  store ptr %13, ptr %"control value 14.9", align 1
  %14 = load ptr, ptr %"control value 14.9", align 1
  %15 = load i32, ptr %14, align 1
  store i32 %15, ptr %"control value 14.10", align 1
  %16 = load ptr, ptr %"control value 14.7", align 1
  %17 = load i32, ptr %"control value 14.10", align 1
  store i32 %17, ptr %16, align 1
  %18 = load ptr, ptr %"control value 14.4", align 1
  store ptr %18, ptr %"control value 14.11", align 1
  %19 = load ptr, ptr %"control value 14.11", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 14.12", align 1
  %21 = load ptr, ptr %"control value 14.5", align 1
  store ptr %21, ptr %"control value 14.13", align 1
  %22 = load ptr, ptr %"control value 14.13", align 1
  %23 = getelementptr i8, ptr %22, i32 4
  store ptr %23, ptr %"control value 14.14", align 1
  %24 = load ptr, ptr %"control value 14.14", align 1
  %25 = load i32, ptr %24, align 1
  store i32 %25, ptr %"control value 14.15", align 1
  %26 = load ptr, ptr %"control value 14.12", align 1
  %27 = load i32, ptr %"control value 14.15", align 1
  store i32 %27, ptr %26, align 1
  %28 = load ptr, ptr %"control value 14.4", align 1
  store ptr %28, ptr %"control value 14.16", align 1
  %29 = load ptr, ptr %"control value 14.16", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 14.17", align 1
  %31 = load ptr, ptr %"control value 14.5", align 1
  store ptr %31, ptr %"control value 14.18", align 1
  %32 = load ptr, ptr %"control value 14.18", align 1
  %33 = getelementptr i8, ptr %32, i32 8
  store ptr %33, ptr %"control value 14.19", align 1
  %34 = load ptr, ptr %"control value 14.19", align 1
  %35 = load i64, ptr %34, align 1
  store i64 %35, ptr %"control value 14.20", align 1
  %36 = load ptr, ptr %"control value 14.17", align 1
  %37 = load i64, ptr %"control value 14.20", align 1
  store i64 %37, ptr %36, align 1
  %38 = load ptr, ptr %"control value 14.4", align 1
  store ptr %38, ptr %"control value 14.21", align 1
  %39 = load ptr, ptr %"control value 14.21", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 14.22", align 1
  %41 = load ptr, ptr %"control value 14.5", align 1
  store ptr %41, ptr %"control value 14.23", align 1
  %42 = load ptr, ptr %"control value 14.23", align 1
  %43 = getelementptr i8, ptr %42, i32 16
  store ptr %43, ptr %"control value 14.24", align 1
  %44 = load ptr, ptr %"control value 14.24", align 1
  %45 = load i64, ptr %44, align 1
  store i64 %45, ptr %"control value 14.25", align 1
  %46 = load ptr, ptr %"control value 14.22", align 1
  %47 = load i64, ptr %"control value 14.25", align 1
  store i64 %47, ptr %46, align 1
  %48 = load i32, ptr %operation, align 1
  store i32 %48, ptr %"control value 14.26", align 1
  %49 = load i32, ptr %"control value 14.26", align 1
  %50 = zext i32 %49 to i64
  %51 = icmp ule i64 %50, 4294967295
  %52 = and i1 true, %51
  br i1 %52, label %valid, label %error

valid:                                            ; preds = %entry
  store i32 %49, ptr %"control value 14.27", align 1
  %53 = load i32, ptr %"control value 14.27", align 1
  store i32 %53, ptr %op, align 1
  %54 = load i32, ptr %op, align 1
  store i32 %54, ptr %"control value 14.28", align 1
  %55 = load i32, ptr %"control value 14.28", align 1
  %56 = icmp eq i32 %55, 0
  %57 = zext i1 %56 to i8
  store i8 %57, ptr %"control value 14.29", align 1
  %58 = load i8, ptr %"control value 14.29", align 1
  %59 = icmp ne i8 %58, 0
  br i1 %59, label %if.body, label %if.else

error:                                            ; preds = %entry
  call void @tower_trap(ptr @26, i32 29450)
  unreachable

if.body:                                          ; preds = %valid
  %60 = load i64, ptr %a, align 1
  store i64 %60, ptr %"control value 14.30", align 1
  %61 = load i64, ptr %b, align 1
  store i64 %61, ptr %"control value 14.31", align 1
  store ptr %"control value 14.32", ptr %"control value 14.33", align 1
  store ptr %layout, ptr %"control value 14.34", align 1
  %62 = load ptr, ptr %"control value 14.33", align 1
  store ptr %62, ptr %"control value 14.35", align 1
  %63 = load ptr, ptr %"control value 14.35", align 1
  %64 = getelementptr i8, ptr %63, i32 0
  store ptr %64, ptr %"control value 14.36", align 1
  %65 = load ptr, ptr %"control value 14.34", align 1
  store ptr %65, ptr %"control value 14.37", align 1
  %66 = load ptr, ptr %"control value 14.37", align 1
  %67 = getelementptr i8, ptr %66, i32 0
  store ptr %67, ptr %"control value 14.38", align 1
  %68 = load ptr, ptr %"control value 14.38", align 1
  %69 = load i32, ptr %68, align 1
  store i32 %69, ptr %"control value 14.39", align 1
  %70 = load ptr, ptr %"control value 14.36", align 1
  %71 = load i32, ptr %"control value 14.39", align 1
  store i32 %71, ptr %70, align 1
  %72 = load ptr, ptr %"control value 14.33", align 1
  store ptr %72, ptr %"control value 14.40", align 1
  %73 = load ptr, ptr %"control value 14.40", align 1
  %74 = getelementptr i8, ptr %73, i32 4
  store ptr %74, ptr %"control value 14.41", align 1
  %75 = load ptr, ptr %"control value 14.34", align 1
  store ptr %75, ptr %"control value 14.42", align 1
  %76 = load ptr, ptr %"control value 14.42", align 1
  %77 = getelementptr i8, ptr %76, i32 4
  store ptr %77, ptr %"control value 14.43", align 1
  %78 = load ptr, ptr %"control value 14.43", align 1
  %79 = load i32, ptr %78, align 1
  store i32 %79, ptr %"control value 14.44", align 1
  %80 = load ptr, ptr %"control value 14.41", align 1
  %81 = load i32, ptr %"control value 14.44", align 1
  store i32 %81, ptr %80, align 1
  %82 = load ptr, ptr %"control value 14.33", align 1
  store ptr %82, ptr %"control value 14.45", align 1
  %83 = load ptr, ptr %"control value 14.45", align 1
  %84 = getelementptr i8, ptr %83, i32 8
  store ptr %84, ptr %"control value 14.46", align 1
  %85 = load ptr, ptr %"control value 14.34", align 1
  store ptr %85, ptr %"control value 14.47", align 1
  %86 = load ptr, ptr %"control value 14.47", align 1
  %87 = getelementptr i8, ptr %86, i32 8
  store ptr %87, ptr %"control value 14.48", align 1
  %88 = load ptr, ptr %"control value 14.48", align 1
  %89 = load i64, ptr %88, align 1
  store i64 %89, ptr %"control value 14.49", align 1
  %90 = load ptr, ptr %"control value 14.46", align 1
  %91 = load i64, ptr %"control value 14.49", align 1
  store i64 %91, ptr %90, align 1
  %92 = load ptr, ptr %"control value 14.33", align 1
  store ptr %92, ptr %"control value 14.50", align 1
  %93 = load ptr, ptr %"control value 14.50", align 1
  %94 = getelementptr i8, ptr %93, i32 16
  store ptr %94, ptr %"control value 14.51", align 1
  %95 = load ptr, ptr %"control value 14.34", align 1
  store ptr %95, ptr %"control value 14.52", align 1
  %96 = load ptr, ptr %"control value 14.52", align 1
  %97 = getelementptr i8, ptr %96, i32 16
  store ptr %97, ptr %"control value 14.53", align 1
  %98 = load ptr, ptr %"control value 14.53", align 1
  %99 = load i64, ptr %98, align 1
  store i64 %99, ptr %"control value 14.54", align 1
  %100 = load ptr, ptr %"control value 14.51", align 1
  %101 = load i64, ptr %"control value 14.54", align 1
  store i64 %101, ptr %100, align 1
  store ptr %"control value 14.32", ptr %"control value 14.55", align 1
  %102 = load i64, ptr %"control value 14.30", align 1
  %103 = load i64, ptr %"control value 14.31", align 1
  %104 = load ptr, ptr %"control value 14.55", align 1
  %105 = call i64 @tower.fn.float_add_bits(i64 %102, i64 %103, ptr %104)
  store i64 %105, ptr %"control value 14.56", align 1
  %106 = load i64, ptr %"control value 14.56", align 1
  ret i64 %106

if.else:                                          ; preds = %valid
  br label %if.end

if.end:                                           ; preds = %if.else
  %107 = load i32, ptr %op, align 1
  store i32 %107, ptr %"control value 14.57", align 1
  %108 = load i32, ptr %"control value 14.57", align 1
  %109 = icmp eq i32 %108, 1
  %110 = zext i1 %109 to i8
  store i8 %110, ptr %"control value 14.58", align 1
  %111 = load i8, ptr %"control value 14.58", align 1
  %112 = icmp ne i8 %111, 0
  br i1 %112, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  %113 = load i64, ptr %a, align 1
  store i64 %113, ptr %"control value 14.59", align 1
  %114 = load i64, ptr %b, align 1
  store i64 %114, ptr %"control value 14.60", align 1
  %115 = getelementptr i8, ptr %layout, i32 8
  %116 = load i64, ptr %115, align 1
  store i64 %116, ptr %"control value 14.61", align 1
  %117 = load i64, ptr %"control value 14.60", align 1
  %118 = load i64, ptr %"control value 14.61", align 1
  %119 = xor i64 %117, %118
  store i64 %119, ptr %"control value 14.62", align 1
  store ptr %"control value 14.63", ptr %"control value 14.64", align 1
  store ptr %layout, ptr %"control value 14.65", align 1
  %120 = load ptr, ptr %"control value 14.64", align 1
  store ptr %120, ptr %"control value 14.66", align 1
  %121 = load ptr, ptr %"control value 14.66", align 1
  %122 = getelementptr i8, ptr %121, i32 0
  store ptr %122, ptr %"control value 14.67", align 1
  %123 = load ptr, ptr %"control value 14.65", align 1
  store ptr %123, ptr %"control value 14.68", align 1
  %124 = load ptr, ptr %"control value 14.68", align 1
  %125 = getelementptr i8, ptr %124, i32 0
  store ptr %125, ptr %"control value 14.69", align 1
  %126 = load ptr, ptr %"control value 14.69", align 1
  %127 = load i32, ptr %126, align 1
  store i32 %127, ptr %"control value 14.70", align 1
  %128 = load ptr, ptr %"control value 14.67", align 1
  %129 = load i32, ptr %"control value 14.70", align 1
  store i32 %129, ptr %128, align 1
  %130 = load ptr, ptr %"control value 14.64", align 1
  store ptr %130, ptr %"control value 14.71", align 1
  %131 = load ptr, ptr %"control value 14.71", align 1
  %132 = getelementptr i8, ptr %131, i32 4
  store ptr %132, ptr %"control value 14.72", align 1
  %133 = load ptr, ptr %"control value 14.65", align 1
  store ptr %133, ptr %"control value 14.73", align 1
  %134 = load ptr, ptr %"control value 14.73", align 1
  %135 = getelementptr i8, ptr %134, i32 4
  store ptr %135, ptr %"control value 14.74", align 1
  %136 = load ptr, ptr %"control value 14.74", align 1
  %137 = load i32, ptr %136, align 1
  store i32 %137, ptr %"control value 14.75", align 1
  %138 = load ptr, ptr %"control value 14.72", align 1
  %139 = load i32, ptr %"control value 14.75", align 1
  store i32 %139, ptr %138, align 1
  %140 = load ptr, ptr %"control value 14.64", align 1
  store ptr %140, ptr %"control value 14.76", align 1
  %141 = load ptr, ptr %"control value 14.76", align 1
  %142 = getelementptr i8, ptr %141, i32 8
  store ptr %142, ptr %"control value 14.77", align 1
  %143 = load ptr, ptr %"control value 14.65", align 1
  store ptr %143, ptr %"control value 14.78", align 1
  %144 = load ptr, ptr %"control value 14.78", align 1
  %145 = getelementptr i8, ptr %144, i32 8
  store ptr %145, ptr %"control value 14.79", align 1
  %146 = load ptr, ptr %"control value 14.79", align 1
  %147 = load i64, ptr %146, align 1
  store i64 %147, ptr %"control value 14.80", align 1
  %148 = load ptr, ptr %"control value 14.77", align 1
  %149 = load i64, ptr %"control value 14.80", align 1
  store i64 %149, ptr %148, align 1
  %150 = load ptr, ptr %"control value 14.64", align 1
  store ptr %150, ptr %"control value 14.81", align 1
  %151 = load ptr, ptr %"control value 14.81", align 1
  %152 = getelementptr i8, ptr %151, i32 16
  store ptr %152, ptr %"control value 14.82", align 1
  %153 = load ptr, ptr %"control value 14.65", align 1
  store ptr %153, ptr %"control value 14.83", align 1
  %154 = load ptr, ptr %"control value 14.83", align 1
  %155 = getelementptr i8, ptr %154, i32 16
  store ptr %155, ptr %"control value 14.84", align 1
  %156 = load ptr, ptr %"control value 14.84", align 1
  %157 = load i64, ptr %156, align 1
  store i64 %157, ptr %"control value 14.85", align 1
  %158 = load ptr, ptr %"control value 14.82", align 1
  %159 = load i64, ptr %"control value 14.85", align 1
  store i64 %159, ptr %158, align 1
  store ptr %"control value 14.63", ptr %"control value 14.86", align 1
  %160 = load i64, ptr %"control value 14.59", align 1
  %161 = load i64, ptr %"control value 14.62", align 1
  %162 = load ptr, ptr %"control value 14.86", align 1
  %163 = call i64 @tower.fn.float_add_bits(i64 %160, i64 %161, ptr %162)
  store i64 %163, ptr %"control value 14.87", align 1
  %164 = load i64, ptr %"control value 14.87", align 1
  ret i64 %164

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %165 = load i32, ptr %op, align 1
  store i32 %165, ptr %"control value 14.88", align 1
  %166 = load i32, ptr %"control value 14.88", align 1
  %167 = icmp eq i32 %166, 2
  %168 = zext i1 %167 to i8
  store i8 %168, ptr %"control value 14.89", align 1
  %169 = load i8, ptr %"control value 14.89", align 1
  %170 = icmp ne i8 %169, 0
  br i1 %170, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %171 = load i64, ptr %a, align 1
  store i64 %171, ptr %"control value 14.90", align 1
  %172 = load i64, ptr %b, align 1
  store i64 %172, ptr %"control value 14.91", align 1
  store ptr %"control value 14.92", ptr %"control value 14.93", align 1
  store ptr %layout, ptr %"control value 14.94", align 1
  %173 = load ptr, ptr %"control value 14.93", align 1
  store ptr %173, ptr %"control value 14.95", align 1
  %174 = load ptr, ptr %"control value 14.95", align 1
  %175 = getelementptr i8, ptr %174, i32 0
  store ptr %175, ptr %"control value 14.96", align 1
  %176 = load ptr, ptr %"control value 14.94", align 1
  store ptr %176, ptr %"control value 14.97", align 1
  %177 = load ptr, ptr %"control value 14.97", align 1
  %178 = getelementptr i8, ptr %177, i32 0
  store ptr %178, ptr %"control value 14.98", align 1
  %179 = load ptr, ptr %"control value 14.98", align 1
  %180 = load i32, ptr %179, align 1
  store i32 %180, ptr %"control value 14.99", align 1
  %181 = load ptr, ptr %"control value 14.96", align 1
  %182 = load i32, ptr %"control value 14.99", align 1
  store i32 %182, ptr %181, align 1
  %183 = load ptr, ptr %"control value 14.93", align 1
  store ptr %183, ptr %"control value 14.100", align 1
  %184 = load ptr, ptr %"control value 14.100", align 1
  %185 = getelementptr i8, ptr %184, i32 4
  store ptr %185, ptr %"control value 14.101", align 1
  %186 = load ptr, ptr %"control value 14.94", align 1
  store ptr %186, ptr %"control value 14.102", align 1
  %187 = load ptr, ptr %"control value 14.102", align 1
  %188 = getelementptr i8, ptr %187, i32 4
  store ptr %188, ptr %"control value 14.103", align 1
  %189 = load ptr, ptr %"control value 14.103", align 1
  %190 = load i32, ptr %189, align 1
  store i32 %190, ptr %"control value 14.104", align 1
  %191 = load ptr, ptr %"control value 14.101", align 1
  %192 = load i32, ptr %"control value 14.104", align 1
  store i32 %192, ptr %191, align 1
  %193 = load ptr, ptr %"control value 14.93", align 1
  store ptr %193, ptr %"control value 14.105", align 1
  %194 = load ptr, ptr %"control value 14.105", align 1
  %195 = getelementptr i8, ptr %194, i32 8
  store ptr %195, ptr %"control value 14.106", align 1
  %196 = load ptr, ptr %"control value 14.94", align 1
  store ptr %196, ptr %"control value 14.107", align 1
  %197 = load ptr, ptr %"control value 14.107", align 1
  %198 = getelementptr i8, ptr %197, i32 8
  store ptr %198, ptr %"control value 14.108", align 1
  %199 = load ptr, ptr %"control value 14.108", align 1
  %200 = load i64, ptr %199, align 1
  store i64 %200, ptr %"control value 14.109", align 1
  %201 = load ptr, ptr %"control value 14.106", align 1
  %202 = load i64, ptr %"control value 14.109", align 1
  store i64 %202, ptr %201, align 1
  %203 = load ptr, ptr %"control value 14.93", align 1
  store ptr %203, ptr %"control value 14.110", align 1
  %204 = load ptr, ptr %"control value 14.110", align 1
  %205 = getelementptr i8, ptr %204, i32 16
  store ptr %205, ptr %"control value 14.111", align 1
  %206 = load ptr, ptr %"control value 14.94", align 1
  store ptr %206, ptr %"control value 14.112", align 1
  %207 = load ptr, ptr %"control value 14.112", align 1
  %208 = getelementptr i8, ptr %207, i32 16
  store ptr %208, ptr %"control value 14.113", align 1
  %209 = load ptr, ptr %"control value 14.113", align 1
  %210 = load i64, ptr %209, align 1
  store i64 %210, ptr %"control value 14.114", align 1
  %211 = load ptr, ptr %"control value 14.111", align 1
  %212 = load i64, ptr %"control value 14.114", align 1
  store i64 %212, ptr %211, align 1
  store ptr %"control value 14.92", ptr %"control value 14.115", align 1
  %213 = load i64, ptr %"control value 14.90", align 1
  %214 = load i64, ptr %"control value 14.91", align 1
  %215 = load ptr, ptr %"control value 14.115", align 1
  %216 = call i64 @tower.fn.float_multiply_bits(i64 %213, i64 %214, ptr %215)
  store i64 %216, ptr %"control value 14.116", align 1
  %217 = load i64, ptr %"control value 14.116", align 1
  ret i64 %217

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %218 = load i32, ptr %op, align 1
  store i32 %218, ptr %"control value 14.117", align 1
  %219 = load i32, ptr %"control value 14.117", align 1
  %220 = icmp eq i32 %219, 3
  %221 = zext i1 %220 to i8
  store i8 %221, ptr %"control value 14.118", align 1
  %222 = load i8, ptr %"control value 14.118", align 1
  %223 = icmp ne i8 %222, 0
  br i1 %223, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %224 = load i64, ptr %a, align 1
  store i64 %224, ptr %"control value 14.119", align 1
  %225 = load i64, ptr %b, align 1
  store i64 %225, ptr %"control value 14.120", align 1
  store ptr %"control value 14.121", ptr %"control value 14.122", align 1
  store ptr %layout, ptr %"control value 14.123", align 1
  %226 = load ptr, ptr %"control value 14.122", align 1
  store ptr %226, ptr %"control value 14.124", align 1
  %227 = load ptr, ptr %"control value 14.124", align 1
  %228 = getelementptr i8, ptr %227, i32 0
  store ptr %228, ptr %"control value 14.125", align 1
  %229 = load ptr, ptr %"control value 14.123", align 1
  store ptr %229, ptr %"control value 14.126", align 1
  %230 = load ptr, ptr %"control value 14.126", align 1
  %231 = getelementptr i8, ptr %230, i32 0
  store ptr %231, ptr %"control value 14.127", align 1
  %232 = load ptr, ptr %"control value 14.127", align 1
  %233 = load i32, ptr %232, align 1
  store i32 %233, ptr %"control value 14.128", align 1
  %234 = load ptr, ptr %"control value 14.125", align 1
  %235 = load i32, ptr %"control value 14.128", align 1
  store i32 %235, ptr %234, align 1
  %236 = load ptr, ptr %"control value 14.122", align 1
  store ptr %236, ptr %"control value 14.129", align 1
  %237 = load ptr, ptr %"control value 14.129", align 1
  %238 = getelementptr i8, ptr %237, i32 4
  store ptr %238, ptr %"control value 14.130", align 1
  %239 = load ptr, ptr %"control value 14.123", align 1
  store ptr %239, ptr %"control value 14.131", align 1
  %240 = load ptr, ptr %"control value 14.131", align 1
  %241 = getelementptr i8, ptr %240, i32 4
  store ptr %241, ptr %"control value 14.132", align 1
  %242 = load ptr, ptr %"control value 14.132", align 1
  %243 = load i32, ptr %242, align 1
  store i32 %243, ptr %"control value 14.133", align 1
  %244 = load ptr, ptr %"control value 14.130", align 1
  %245 = load i32, ptr %"control value 14.133", align 1
  store i32 %245, ptr %244, align 1
  %246 = load ptr, ptr %"control value 14.122", align 1
  store ptr %246, ptr %"control value 14.134", align 1
  %247 = load ptr, ptr %"control value 14.134", align 1
  %248 = getelementptr i8, ptr %247, i32 8
  store ptr %248, ptr %"control value 14.135", align 1
  %249 = load ptr, ptr %"control value 14.123", align 1
  store ptr %249, ptr %"control value 14.136", align 1
  %250 = load ptr, ptr %"control value 14.136", align 1
  %251 = getelementptr i8, ptr %250, i32 8
  store ptr %251, ptr %"control value 14.137", align 1
  %252 = load ptr, ptr %"control value 14.137", align 1
  %253 = load i64, ptr %252, align 1
  store i64 %253, ptr %"control value 14.138", align 1
  %254 = load ptr, ptr %"control value 14.135", align 1
  %255 = load i64, ptr %"control value 14.138", align 1
  store i64 %255, ptr %254, align 1
  %256 = load ptr, ptr %"control value 14.122", align 1
  store ptr %256, ptr %"control value 14.139", align 1
  %257 = load ptr, ptr %"control value 14.139", align 1
  %258 = getelementptr i8, ptr %257, i32 16
  store ptr %258, ptr %"control value 14.140", align 1
  %259 = load ptr, ptr %"control value 14.123", align 1
  store ptr %259, ptr %"control value 14.141", align 1
  %260 = load ptr, ptr %"control value 14.141", align 1
  %261 = getelementptr i8, ptr %260, i32 16
  store ptr %261, ptr %"control value 14.142", align 1
  %262 = load ptr, ptr %"control value 14.142", align 1
  %263 = load i64, ptr %262, align 1
  store i64 %263, ptr %"control value 14.143", align 1
  %264 = load ptr, ptr %"control value 14.140", align 1
  %265 = load i64, ptr %"control value 14.143", align 1
  store i64 %265, ptr %264, align 1
  store ptr %"control value 14.121", ptr %"control value 14.144", align 1
  %266 = load i64, ptr %"control value 14.119", align 1
  %267 = load i64, ptr %"control value 14.120", align 1
  %268 = load ptr, ptr %"control value 14.144", align 1
  %269 = call i64 @tower.fn.float_divide_bits(i64 %266, i64 %267, ptr %268)
  store i64 %269, ptr %"control value 14.145", align 1
  %270 = load i64, ptr %"control value 14.145", align 1
  ret i64 %270

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %271 = load i64, ptr %a, align 1
  store i64 %271, ptr %"control value 14.146", align 1
  %272 = load i64, ptr %b, align 1
  store i64 %272, ptr %"control value 14.147", align 1
  store ptr %"control value 14.148", ptr %"control value 14.149", align 1
  store ptr %layout, ptr %"control value 14.150", align 1
  %273 = load ptr, ptr %"control value 14.149", align 1
  store ptr %273, ptr %"control value 14.151", align 1
  %274 = load ptr, ptr %"control value 14.151", align 1
  %275 = getelementptr i8, ptr %274, i32 0
  store ptr %275, ptr %"control value 14.152", align 1
  %276 = load ptr, ptr %"control value 14.150", align 1
  store ptr %276, ptr %"control value 14.153", align 1
  %277 = load ptr, ptr %"control value 14.153", align 1
  %278 = getelementptr i8, ptr %277, i32 0
  store ptr %278, ptr %"control value 14.154", align 1
  %279 = load ptr, ptr %"control value 14.154", align 1
  %280 = load i32, ptr %279, align 1
  store i32 %280, ptr %"control value 14.155", align 1
  %281 = load ptr, ptr %"control value 14.152", align 1
  %282 = load i32, ptr %"control value 14.155", align 1
  store i32 %282, ptr %281, align 1
  %283 = load ptr, ptr %"control value 14.149", align 1
  store ptr %283, ptr %"control value 14.156", align 1
  %284 = load ptr, ptr %"control value 14.156", align 1
  %285 = getelementptr i8, ptr %284, i32 4
  store ptr %285, ptr %"control value 14.157", align 1
  %286 = load ptr, ptr %"control value 14.150", align 1
  store ptr %286, ptr %"control value 14.158", align 1
  %287 = load ptr, ptr %"control value 14.158", align 1
  %288 = getelementptr i8, ptr %287, i32 4
  store ptr %288, ptr %"control value 14.159", align 1
  %289 = load ptr, ptr %"control value 14.159", align 1
  %290 = load i32, ptr %289, align 1
  store i32 %290, ptr %"control value 14.160", align 1
  %291 = load ptr, ptr %"control value 14.157", align 1
  %292 = load i32, ptr %"control value 14.160", align 1
  store i32 %292, ptr %291, align 1
  %293 = load ptr, ptr %"control value 14.149", align 1
  store ptr %293, ptr %"control value 14.161", align 1
  %294 = load ptr, ptr %"control value 14.161", align 1
  %295 = getelementptr i8, ptr %294, i32 8
  store ptr %295, ptr %"control value 14.162", align 1
  %296 = load ptr, ptr %"control value 14.150", align 1
  store ptr %296, ptr %"control value 14.163", align 1
  %297 = load ptr, ptr %"control value 14.163", align 1
  %298 = getelementptr i8, ptr %297, i32 8
  store ptr %298, ptr %"control value 14.164", align 1
  %299 = load ptr, ptr %"control value 14.164", align 1
  %300 = load i64, ptr %299, align 1
  store i64 %300, ptr %"control value 14.165", align 1
  %301 = load ptr, ptr %"control value 14.162", align 1
  %302 = load i64, ptr %"control value 14.165", align 1
  store i64 %302, ptr %301, align 1
  %303 = load ptr, ptr %"control value 14.149", align 1
  store ptr %303, ptr %"control value 14.166", align 1
  %304 = load ptr, ptr %"control value 14.166", align 1
  %305 = getelementptr i8, ptr %304, i32 16
  store ptr %305, ptr %"control value 14.167", align 1
  %306 = load ptr, ptr %"control value 14.150", align 1
  store ptr %306, ptr %"control value 14.168", align 1
  %307 = load ptr, ptr %"control value 14.168", align 1
  %308 = getelementptr i8, ptr %307, i32 16
  store ptr %308, ptr %"control value 14.169", align 1
  %309 = load ptr, ptr %"control value 14.169", align 1
  %310 = load i64, ptr %309, align 1
  store i64 %310, ptr %"control value 14.170", align 1
  %311 = load ptr, ptr %"control value 14.167", align 1
  %312 = load i64, ptr %"control value 14.170", align 1
  store i64 %312, ptr %311, align 1
  store ptr %"control value 14.148", ptr %"control value 14.171", align 1
  %313 = load i64, ptr %"control value 14.146", align 1
  %314 = load i64, ptr %"control value 14.147", align 1
  %315 = load ptr, ptr %"control value 14.171", align 1
  %316 = call i32 @tower.fn.float_order(i64 %313, i64 %314, ptr %315)
  store i32 %316, ptr %"control value 14.172", align 1
  %317 = load i32, ptr %"control value 14.172", align 1
  store i32 %317, ptr %order, align 1
  %318 = load i32, ptr %op, align 1
  store i32 %318, ptr %"control value 14.173", align 1
  %319 = load i32, ptr %"control value 14.173", align 1
  %320 = icmp eq i32 %319, 8
  %321 = zext i1 %320 to i8
  store i8 %321, ptr %"control value 14.174", align 1
  %322 = load i8, ptr %"control value 14.174", align 1
  %323 = icmp ne i8 %322, 0
  br i1 %323, label %if.body10, label %if.else11

if.body10:                                        ; preds = %if.end9
  %324 = load i32, ptr %order, align 1
  store i32 %324, ptr %"control value 14.175", align 1
  %325 = load i32, ptr %"control value 14.175", align 1
  %326 = icmp eq i32 %325, 0
  %327 = zext i1 %326 to i8
  store i8 %327, ptr %"control value 14.176", align 1
  %328 = load i8, ptr %"control value 14.176", align 1
  %329 = zext i8 %328 to i64
  %330 = icmp ule i64 %329, -1
  %331 = and i1 true, %330
  br i1 %331, label %valid13, label %error14

if.else11:                                        ; preds = %if.end9
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %332 = load i32, ptr %op, align 1
  store i32 %332, ptr %"control value 14.178", align 1
  %333 = load i32, ptr %"control value 14.178", align 1
  %334 = icmp eq i32 %333, 9
  %335 = zext i1 %334 to i8
  store i8 %335, ptr %"control value 14.179", align 1
  %336 = load i8, ptr %"control value 14.179", align 1
  %337 = icmp ne i8 %336, 0
  br i1 %337, label %if.body15, label %if.else16

valid13:                                          ; preds = %if.body10
  %338 = zext i8 %328 to i64
  store i64 %338, ptr %"control value 14.177", align 1
  %339 = load i64, ptr %"control value 14.177", align 1
  ret i64 %339

error14:                                          ; preds = %if.body10
  call void @tower_trap(ptr @27, i32 29943)
  unreachable

if.body15:                                        ; preds = %if.end12
  %340 = load i32, ptr %order, align 1
  store i32 %340, ptr %"control value 14.180", align 1
  %341 = load i32, ptr %"control value 14.180", align 1
  %342 = icmp ne i32 %341, 0
  %343 = zext i1 %342 to i8
  store i8 %343, ptr %"control value 14.181", align 1
  %344 = load i8, ptr %"control value 14.181", align 1
  %345 = zext i8 %344 to i64
  %346 = icmp ule i64 %345, -1
  %347 = and i1 true, %346
  br i1 %347, label %valid18, label %error19

if.else16:                                        ; preds = %if.end12
  br label %if.end17

if.end17:                                         ; preds = %if.else16
  %348 = load i32, ptr %op, align 1
  store i32 %348, ptr %"control value 14.183", align 1
  %349 = load i32, ptr %"control value 14.183", align 1
  %350 = icmp eq i32 %349, 10
  %351 = zext i1 %350 to i8
  store i8 %351, ptr %"control value 14.184", align 1
  %352 = load i8, ptr %"control value 14.184", align 1
  %353 = icmp ne i8 %352, 0
  br i1 %353, label %if.body20, label %if.else21

valid18:                                          ; preds = %if.body15
  %354 = zext i8 %344 to i64
  store i64 %354, ptr %"control value 14.182", align 1
  %355 = load i64, ptr %"control value 14.182", align 1
  ret i64 %355

error19:                                          ; preds = %if.body15
  call void @tower_trap(ptr @28, i32 30032)
  unreachable

if.body20:                                        ; preds = %if.end17
  %356 = load i32, ptr %order, align 1
  store i32 %356, ptr %"control value 14.185", align 1
  %357 = load i32, ptr %"control value 14.185", align 1
  %358 = icmp eq i32 %357, -1
  %359 = zext i1 %358 to i8
  store i8 %359, ptr %"control value 14.186", align 1
  %360 = load i8, ptr %"control value 14.186", align 1
  %361 = zext i8 %360 to i64
  %362 = icmp ule i64 %361, -1
  %363 = and i1 true, %362
  br i1 %363, label %valid23, label %error24

if.else21:                                        ; preds = %if.end17
  br label %if.end22

if.end22:                                         ; preds = %if.else21
  %364 = load i32, ptr %op, align 1
  store i32 %364, ptr %"control value 14.188", align 1
  %365 = load i32, ptr %"control value 14.188", align 1
  %366 = icmp eq i32 %365, 11
  %367 = zext i1 %366 to i8
  store i8 %367, ptr %"control value 14.189", align 1
  %368 = load i8, ptr %"control value 14.189", align 1
  %369 = icmp ne i8 %368, 0
  br i1 %369, label %if.body25, label %if.else26

valid23:                                          ; preds = %if.body20
  %370 = zext i8 %360 to i64
  store i64 %370, ptr %"control value 14.187", align 1
  %371 = load i64, ptr %"control value 14.187", align 1
  ret i64 %371

error24:                                          ; preds = %if.body20
  call void @tower_trap(ptr @29, i32 30117)
  unreachable

if.body25:                                        ; preds = %if.end22
  %372 = load i32, ptr %order, align 1
  store i32 %372, ptr %"control value 14.190", align 1
  %373 = load i32, ptr %"control value 14.190", align 1
  %374 = icmp eq i32 %373, -1
  %375 = zext i1 %374 to i8
  store i8 %375, ptr %"control value 14.191", align 1
  %376 = load i8, ptr %"control value 14.191", align 1
  store i8 %376, ptr %"control value 14.192", align 1
  %377 = load i8, ptr %"control value 14.191", align 1
  %378 = icmp ne i8 %377, 0
  br i1 %378, label %if.body28, label %if.else29

if.else26:                                        ; preds = %if.end22
  br label %if.end27

if.end27:                                         ; preds = %if.else26
  %379 = load i32, ptr %op, align 1
  store i32 %379, ptr %"control value 14.196", align 1
  %380 = load i32, ptr %"control value 14.196", align 1
  %381 = icmp eq i32 %380, 12
  %382 = zext i1 %381 to i8
  store i8 %382, ptr %"control value 14.197", align 1
  %383 = load i8, ptr %"control value 14.197", align 1
  %384 = icmp ne i8 %383, 0
  br i1 %384, label %if.body33, label %if.else34

if.body28:                                        ; preds = %if.body25
  br label %if.end30

if.else29:                                        ; preds = %if.body25
  %385 = load i32, ptr %order, align 1
  store i32 %385, ptr %"control value 14.193", align 1
  %386 = load i32, ptr %"control value 14.193", align 1
  %387 = icmp eq i32 %386, 0
  %388 = zext i1 %387 to i8
  store i8 %388, ptr %"control value 14.194", align 1
  %389 = load i8, ptr %"control value 14.194", align 1
  store i8 %389, ptr %"control value 14.192", align 1
  br label %if.end30

if.end30:                                         ; preds = %if.else29, %if.body28
  %390 = load i8, ptr %"control value 14.192", align 1
  %391 = zext i8 %390 to i64
  %392 = icmp ule i64 %391, -1
  %393 = and i1 true, %392
  br i1 %393, label %valid31, label %error32

valid31:                                          ; preds = %if.end30
  %394 = zext i8 %390 to i64
  store i64 %394, ptr %"control value 14.195", align 1
  %395 = load i64, ptr %"control value 14.195", align 1
  ret i64 %395

error32:                                          ; preds = %if.end30
  call void @tower_trap(ptr @30, i32 30206)
  unreachable

if.body33:                                        ; preds = %if.end27
  %396 = load i32, ptr %order, align 1
  store i32 %396, ptr %"control value 14.198", align 1
  %397 = load i32, ptr %"control value 14.198", align 1
  %398 = icmp eq i32 %397, 1
  %399 = zext i1 %398 to i8
  store i8 %399, ptr %"control value 14.199", align 1
  %400 = load i8, ptr %"control value 14.199", align 1
  %401 = zext i8 %400 to i64
  %402 = icmp ule i64 %401, -1
  %403 = and i1 true, %402
  br i1 %403, label %valid36, label %error37

if.else34:                                        ; preds = %if.end27
  br label %if.end35

if.end35:                                         ; preds = %if.else34
  %404 = load i32, ptr %op, align 1
  store i32 %404, ptr %"control value 14.201", align 1
  %405 = load i32, ptr %"control value 14.201", align 1
  %406 = icmp eq i32 %405, 13
  %407 = zext i1 %406 to i8
  store i8 %407, ptr %"control value 14.202", align 1
  %408 = load i8, ptr %"control value 14.202", align 1
  %409 = icmp ne i8 %408, 0
  br i1 %409, label %if.body38, label %if.else39

valid36:                                          ; preds = %if.body33
  %410 = zext i8 %400 to i64
  store i64 %410, ptr %"control value 14.200", align 1
  %411 = load i64, ptr %"control value 14.200", align 1
  ret i64 %411

error37:                                          ; preds = %if.body33
  call void @tower_trap(ptr @31, i32 30322)
  unreachable

if.body38:                                        ; preds = %if.end35
  %412 = load i32, ptr %order, align 1
  store i32 %412, ptr %"control value 14.203", align 1
  %413 = load i32, ptr %"control value 14.203", align 1
  %414 = icmp eq i32 %413, 1
  %415 = zext i1 %414 to i8
  store i8 %415, ptr %"control value 14.204", align 1
  %416 = load i8, ptr %"control value 14.204", align 1
  store i8 %416, ptr %"control value 14.205", align 1
  %417 = load i8, ptr %"control value 14.204", align 1
  %418 = icmp ne i8 %417, 0
  br i1 %418, label %if.body41, label %if.else42

if.else39:                                        ; preds = %if.end35
  br label %if.end40

if.end40:                                         ; preds = %if.else39
  call void @tower_trap(ptr @tower.string.1, i32 0)
  unreachable

if.body41:                                        ; preds = %if.body38
  br label %if.end43

if.else42:                                        ; preds = %if.body38
  %419 = load i32, ptr %order, align 1
  store i32 %419, ptr %"control value 14.206", align 1
  %420 = load i32, ptr %"control value 14.206", align 1
  %421 = icmp eq i32 %420, 0
  %422 = zext i1 %421 to i8
  store i8 %422, ptr %"control value 14.207", align 1
  %423 = load i8, ptr %"control value 14.207", align 1
  store i8 %423, ptr %"control value 14.205", align 1
  br label %if.end43

if.end43:                                         ; preds = %if.else42, %if.body41
  %424 = load i8, ptr %"control value 14.205", align 1
  %425 = zext i8 %424 to i64
  %426 = icmp ule i64 %425, -1
  %427 = and i1 true, %426
  br i1 %427, label %valid44, label %error45

valid44:                                          ; preds = %if.end43
  %428 = zext i8 %424 to i64
  store i64 %428, ptr %"control value 14.208", align 1
  %429 = load i64, ptr %"control value 14.208", align 1
  ret i64 %429

error45:                                          ; preds = %if.end43
  call void @tower_trap(ptr @32, i32 30417)
  unreachable
}

define internal i64 @tower.fn.float_integer_mask(i32 %0) {
entry:
  %width = alloca i32, align 4
  %"control value 15.0" = alloca i32, align 4
  %"control value 15.1" = alloca i32, align 4
  %"control value 15.2" = alloca i8, align 1
  %"control value 15.3" = alloca i64, align 8
  %"control value 15.4" = alloca i64, align 8
  %"control value 15.5" = alloca i64, align 8
  %"control value 15.6" = alloca i64, align 8
  %"control value 15.7" = alloca i32, align 4
  %"control value 15.8" = alloca i32, align 4
  %"control value 15.9" = alloca i32, align 4
  %"control value 15.10" = alloca i64, align 8
  %"control value 15.11" = alloca i8, align 1
  %"control value 15.12" = alloca i64, align 8
  %"control value 15.13" = alloca i32, align 4
  %"control value 15.14" = alloca i64, align 8
  store i32 %0, ptr %width, align 1
  %1 = load i32, ptr %width, align 1
  store i32 %1, ptr %"control value 15.0", align 1
  store i32 64, ptr %"control value 15.1", align 1
  %2 = load i32, ptr %"control value 15.0", align 1
  %3 = load i32, ptr %"control value 15.1", align 1
  %4 = icmp eq i32 %2, %3
  %5 = zext i1 %4 to i8
  store i8 %5, ptr %"control value 15.2", align 1
  store i64 0, ptr %"control value 15.3", align 1
  %6 = load i8, ptr %"control value 15.2", align 1
  %7 = icmp ne i8 %6, 0
  br i1 %7, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br i1 true, label %valid, label %error

if.else:                                          ; preds = %entry
  br i1 true, label %valid1, label %error2

if.end:                                           ; preds = %loop.end, %valid
  %8 = load i64, ptr %"control value 15.3", align 1
  ret i64 %8

valid:                                            ; preds = %if.body
  store i64 0, ptr %"control value 15.4", align 1
  %9 = load i64, ptr %"control value 15.4", align 1
  %10 = xor i64 -1, %9
  store i64 %10, ptr %"control value 15.5", align 1
  %11 = load i64, ptr %"control value 15.5", align 1
  store i64 %11, ptr %"control value 15.3", align 1
  br label %if.end

error:                                            ; preds = %if.body
  call void @tower_trap(ptr @33, i32 30609)
  unreachable

valid1:                                           ; preds = %if.else
  store i64 1, ptr %"control value 15.6", align 1
  %12 = load i32, ptr %width, align 1
  store i32 %12, ptr %"control value 15.7", align 1
  %13 = load i32, ptr %"control value 15.7", align 1
  %14 = and i32 %13, 63
  store i32 %14, ptr %"control value 15.8", align 1
  %15 = load i32, ptr %"control value 15.8", align 1
  store i32 %15, ptr %"control value 15.9", align 1
  %16 = load i64, ptr %"control value 15.6", align 1
  store i64 %16, ptr %"control value 15.10", align 1
  br label %loop

error2:                                           ; preds = %if.else
  call void @tower_trap(ptr @34, i32 30609)
  unreachable

loop:                                             ; preds = %if.end5, %valid1
  %17 = load i32, ptr %"control value 15.9", align 1
  %18 = icmp eq i32 %17, 0
  %19 = zext i1 %18 to i8
  store i8 %19, ptr %"control value 15.11", align 1
  %20 = load i8, ptr %"control value 15.11", align 1
  %21 = icmp ne i8 %20, 0
  br i1 %21, label %if.body3, label %if.else4

loop.end:                                         ; preds = %if.body3
  %22 = load i64, ptr %"control value 15.10", align 1
  %23 = sub i64 %22, 1
  store i64 %23, ptr %"control value 15.14", align 1
  %24 = load i64, ptr %"control value 15.14", align 1
  store i64 %24, ptr %"control value 15.3", align 1
  br label %if.end

if.body3:                                         ; preds = %loop
  br label %loop.end

if.else4:                                         ; preds = %loop
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  %25 = load i64, ptr %"control value 15.10", align 1
  %26 = mul i64 %25, 2
  store i64 %26, ptr %"control value 15.12", align 1
  %27 = load i64, ptr %"control value 15.12", align 1
  store i64 %27, ptr %"control value 15.10", align 1
  %28 = load i32, ptr %"control value 15.9", align 1
  %29 = sub i32 %28, 1
  store i32 %29, ptr %"control value 15.13", align 1
  %30 = load i32, ptr %"control value 15.13", align 1
  store i32 %30, ptr %"control value 15.9", align 1
  br label %loop
}

define internal i64 @tower.fn.tower_float_from_integer(i64 %0, i32 %1, i8 zeroext %2, i32 %3) {
entry:
  %raw = alloca i64, align 8
  %integer_width = alloca i32, align 4
  %signed = alloca i8, align 1
  %width = alloca i32, align 4
  %layout = alloca [24 x i8], align 8
  %mask = alloca i64, align 8
  %negative = alloca i8, align 1
  %magnitude = alloca i64, align 8
  %exponent = alloca i32, align 4
  %scan = alloca i64, align 8
  %"control check 16.0" = alloca i8, align 1
  %precision = alloca i32, align 4
  %extended = alloca i64, align 8
  %"control value 16.0" = alloca ptr, align 4
  %"control value 16.1" = alloca [24 x i8], align 8
  %"control value 16.2" = alloca i32, align 4
  %"control value 16.3" = alloca ptr, align 4
  %"control value 16.4" = alloca ptr, align 4
  %"control value 16.5" = alloca ptr, align 4
  %"control value 16.6" = alloca ptr, align 4
  %"control value 16.7" = alloca ptr, align 4
  %"control value 16.8" = alloca ptr, align 4
  %"control value 16.9" = alloca ptr, align 4
  %"control value 16.10" = alloca i32, align 4
  %"control value 16.11" = alloca ptr, align 4
  %"control value 16.12" = alloca ptr, align 4
  %"control value 16.13" = alloca ptr, align 4
  %"control value 16.14" = alloca ptr, align 4
  %"control value 16.15" = alloca i32, align 4
  %"control value 16.16" = alloca ptr, align 4
  %"control value 16.17" = alloca ptr, align 4
  %"control value 16.18" = alloca ptr, align 4
  %"control value 16.19" = alloca ptr, align 4
  %"control value 16.20" = alloca i64, align 8
  %"control value 16.21" = alloca ptr, align 4
  %"control value 16.22" = alloca ptr, align 4
  %"control value 16.23" = alloca ptr, align 4
  %"control value 16.24" = alloca ptr, align 4
  %"control value 16.25" = alloca i64, align 8
  %"control value 16.26" = alloca i32, align 4
  %"control value 16.27" = alloca i64, align 8
  %"control value 16.28" = alloca ptr, align 4
  %"control value 16.29" = alloca i64, align 8
  %"control value 16.30" = alloca i64, align 8
  %"control value 16.31" = alloca i64, align 8
  %"control value 16.32" = alloca i8, align 1
  %"control value 16.33" = alloca i8, align 1
  %"control value 16.34" = alloca i64, align 8
  %"control value 16.35" = alloca i64, align 8
  %"control value 16.36" = alloca i32, align 4
  %"control value 16.37" = alloca i32, align 4
  %"control value 16.38" = alloca i64, align 8
  %"control value 16.39" = alloca i8, align 1
  %"control value 16.40" = alloca i64, align 8
  %"control value 16.41" = alloca i32, align 4
  %"control value 16.42" = alloca i64, align 8
  %"control value 16.43" = alloca i64, align 8
  %"control value 16.44" = alloca i8, align 1
  %"control value 16.45" = alloca i8, align 1
  %"control value 16.46" = alloca i64, align 8
  %"control value 16.47" = alloca i64, align 8
  %"control value 16.48" = alloca i64, align 8
  %"control value 16.49" = alloca i64, align 8
  %"control value 16.50" = alloca i64, align 8
  %"control value 16.51" = alloca i64, align 8
  %"control value 16.52" = alloca i64, align 8
  %"control value 16.53" = alloca i64, align 8
  %"control value 16.54" = alloca i8, align 1
  %"control value 16.55" = alloca i64, align 8
  %"control value 16.56" = alloca i64, align 8
  %"control value 16.57" = alloca i8, align 1
  %"control value 16.58" = alloca i8, align 1
  %"control value 16.59" = alloca ptr, align 4
  %"control value 16.60" = alloca i64, align 8
  %"control value 16.61" = alloca i32, align 4
  %"control value 16.62" = alloca i32, align 4
  %"control value 16.63" = alloca i64, align 8
  %"control value 16.64" = alloca i8, align 1
  %"control value 16.65" = alloca i64, align 8
  %"control value 16.66" = alloca i32, align 4
  %"control value 16.67" = alloca ptr, align 4
  %"control value 16.68" = alloca i32, align 4
  %"control value 16.69" = alloca i32, align 4
  %"control value 16.70" = alloca i32, align 4
  %"control value 16.71" = alloca i32, align 4
  %"control value 16.72" = alloca i32, align 4
  %"control value 16.73" = alloca i32, align 4
  %"control value 16.74" = alloca i32, align 4
  %"control value 16.75" = alloca i8, align 1
  %"control value 16.76" = alloca i64, align 8
  %"control value 16.77" = alloca i64, align 8
  %"control value 16.78" = alloca i32, align 4
  %"control value 16.79" = alloca i32, align 4
  %"control value 16.80" = alloca i32, align 4
  %"control value 16.81" = alloca i64, align 8
  %"control value 16.82" = alloca i64, align 8
  %"control value 16.83" = alloca i32, align 4
  %"control value 16.84" = alloca i32, align 4
  %"control value 16.85" = alloca i32, align 4
  %"control value 16.86" = alloca i32, align 4
  %"control value 16.87" = alloca i32, align 4
  %"control value 16.88" = alloca i64, align 8
  %"control value 16.89" = alloca i8, align 1
  %"control value 16.90" = alloca i64, align 8
  %"control value 16.91" = alloca i32, align 4
  %"control value 16.92" = alloca i8, align 1
  %"control value 16.93" = alloca i32, align 4
  %"control value 16.94" = alloca i32, align 4
  %"control value 16.95" = alloca i64, align 8
  %"control value 16.96" = alloca [24 x i8], align 8
  %"control value 16.97" = alloca ptr, align 4
  %"control value 16.98" = alloca ptr, align 4
  %"control value 16.99" = alloca ptr, align 4
  %"control value 16.100" = alloca ptr, align 4
  %"control value 16.101" = alloca ptr, align 4
  %"control value 16.102" = alloca ptr, align 4
  %"control value 16.103" = alloca i32, align 4
  %"control value 16.104" = alloca ptr, align 4
  %"control value 16.105" = alloca ptr, align 4
  %"control value 16.106" = alloca ptr, align 4
  %"control value 16.107" = alloca ptr, align 4
  %"control value 16.108" = alloca i32, align 4
  %"control value 16.109" = alloca ptr, align 4
  %"control value 16.110" = alloca ptr, align 4
  %"control value 16.111" = alloca ptr, align 4
  %"control value 16.112" = alloca ptr, align 4
  %"control value 16.113" = alloca i64, align 8
  %"control value 16.114" = alloca ptr, align 4
  %"control value 16.115" = alloca ptr, align 4
  %"control value 16.116" = alloca ptr, align 4
  %"control value 16.117" = alloca ptr, align 4
  %"control value 16.118" = alloca i64, align 8
  %"control value 16.119" = alloca ptr, align 4
  %"control value 16.120" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %integer_width, align 1
  store i8 %2, ptr %signed, align 1
  store i32 %3, ptr %width, align 1
  store ptr %layout, ptr %"control value 16.0", align 1
  %4 = load i32, ptr %width, align 1
  store i32 %4, ptr %"control value 16.2", align 1
  store ptr %"control value 16.1", ptr %"control value 16.3", align 1
  %5 = load i32, ptr %"control value 16.2", align 1
  %6 = load ptr, ptr %"control value 16.3", align 1
  call void @tower.fn.float_layout(i32 %5, ptr %6)
  %7 = load ptr, ptr %"control value 16.0", align 1
  store ptr %7, ptr %"control value 16.4", align 1
  store ptr %"control value 16.1", ptr %"control value 16.5", align 1
  %8 = load ptr, ptr %"control value 16.4", align 1
  store ptr %8, ptr %"control value 16.6", align 1
  %9 = load ptr, ptr %"control value 16.6", align 1
  %10 = getelementptr i8, ptr %9, i32 0
  store ptr %10, ptr %"control value 16.7", align 1
  %11 = load ptr, ptr %"control value 16.5", align 1
  store ptr %11, ptr %"control value 16.8", align 1
  %12 = load ptr, ptr %"control value 16.8", align 1
  %13 = getelementptr i8, ptr %12, i32 0
  store ptr %13, ptr %"control value 16.9", align 1
  %14 = load ptr, ptr %"control value 16.9", align 1
  %15 = load i32, ptr %14, align 1
  store i32 %15, ptr %"control value 16.10", align 1
  %16 = load ptr, ptr %"control value 16.7", align 1
  %17 = load i32, ptr %"control value 16.10", align 1
  store i32 %17, ptr %16, align 1
  %18 = load ptr, ptr %"control value 16.4", align 1
  store ptr %18, ptr %"control value 16.11", align 1
  %19 = load ptr, ptr %"control value 16.11", align 1
  %20 = getelementptr i8, ptr %19, i32 4
  store ptr %20, ptr %"control value 16.12", align 1
  %21 = load ptr, ptr %"control value 16.5", align 1
  store ptr %21, ptr %"control value 16.13", align 1
  %22 = load ptr, ptr %"control value 16.13", align 1
  %23 = getelementptr i8, ptr %22, i32 4
  store ptr %23, ptr %"control value 16.14", align 1
  %24 = load ptr, ptr %"control value 16.14", align 1
  %25 = load i32, ptr %24, align 1
  store i32 %25, ptr %"control value 16.15", align 1
  %26 = load ptr, ptr %"control value 16.12", align 1
  %27 = load i32, ptr %"control value 16.15", align 1
  store i32 %27, ptr %26, align 1
  %28 = load ptr, ptr %"control value 16.4", align 1
  store ptr %28, ptr %"control value 16.16", align 1
  %29 = load ptr, ptr %"control value 16.16", align 1
  %30 = getelementptr i8, ptr %29, i32 8
  store ptr %30, ptr %"control value 16.17", align 1
  %31 = load ptr, ptr %"control value 16.5", align 1
  store ptr %31, ptr %"control value 16.18", align 1
  %32 = load ptr, ptr %"control value 16.18", align 1
  %33 = getelementptr i8, ptr %32, i32 8
  store ptr %33, ptr %"control value 16.19", align 1
  %34 = load ptr, ptr %"control value 16.19", align 1
  %35 = load i64, ptr %34, align 1
  store i64 %35, ptr %"control value 16.20", align 1
  %36 = load ptr, ptr %"control value 16.17", align 1
  %37 = load i64, ptr %"control value 16.20", align 1
  store i64 %37, ptr %36, align 1
  %38 = load ptr, ptr %"control value 16.4", align 1
  store ptr %38, ptr %"control value 16.21", align 1
  %39 = load ptr, ptr %"control value 16.21", align 1
  %40 = getelementptr i8, ptr %39, i32 16
  store ptr %40, ptr %"control value 16.22", align 1
  %41 = load ptr, ptr %"control value 16.5", align 1
  store ptr %41, ptr %"control value 16.23", align 1
  %42 = load ptr, ptr %"control value 16.23", align 1
  %43 = getelementptr i8, ptr %42, i32 16
  store ptr %43, ptr %"control value 16.24", align 1
  %44 = load ptr, ptr %"control value 16.24", align 1
  %45 = load i64, ptr %44, align 1
  store i64 %45, ptr %"control value 16.25", align 1
  %46 = load ptr, ptr %"control value 16.22", align 1
  %47 = load i64, ptr %"control value 16.25", align 1
  store i64 %47, ptr %46, align 1
  %48 = load i32, ptr %integer_width, align 1
  store i32 %48, ptr %"control value 16.26", align 1
  %49 = load i32, ptr %"control value 16.26", align 1
  %50 = call i64 @tower.fn.float_integer_mask(i32 %49)
  store i64 %50, ptr %"control value 16.27", align 1
  %51 = load i64, ptr %"control value 16.27", align 1
  store i64 %51, ptr %mask, align 1
  store ptr %raw, ptr %"control value 16.28", align 1
  %52 = load ptr, ptr %"control value 16.28", align 1
  %53 = load i64, ptr %52, align 1
  store i64 %53, ptr %"control value 16.29", align 1
  %54 = load i64, ptr %mask, align 1
  store i64 %54, ptr %"control value 16.30", align 1
  %55 = load i64, ptr %"control value 16.29", align 1
  %56 = load i64, ptr %"control value 16.30", align 1
  %57 = and i64 %55, %56
  store i64 %57, ptr %"control value 16.31", align 1
  %58 = load ptr, ptr %"control value 16.28", align 1
  %59 = load i64, ptr %"control value 16.31", align 1
  store i64 %59, ptr %58, align 1
  %60 = load i8, ptr %signed, align 1
  store i8 %60, ptr %"control value 16.32", align 1
  %61 = load i8, ptr %"control value 16.32", align 1
  store i8 %61, ptr %"control value 16.33", align 1
  %62 = load i8, ptr %"control value 16.32", align 1
  %63 = icmp ne i8 %62, 0
  br i1 %63, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %64 = load i64, ptr %raw, align 1
  store i64 %64, ptr %"control value 16.34", align 1
  %65 = load i64, ptr %mask, align 1
  store i64 %65, ptr %"control value 16.35", align 1
  store i32 1, ptr %"control value 16.36", align 1
  %66 = load i32, ptr %"control value 16.36", align 1
  store i32 %66, ptr %"control value 16.37", align 1
  %67 = load i64, ptr %"control value 16.35", align 1
  store i64 %67, ptr %"control value 16.38", align 1
  br label %loop

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %loop.end, %if.else
  %68 = load i8, ptr %"control value 16.33", align 1
  store i8 %68, ptr %negative, align 1
  %69 = load i8, ptr %negative, align 1
  store i8 %69, ptr %"control value 16.45", align 1
  store i64 0, ptr %"control value 16.46", align 1
  %70 = load i8, ptr %"control value 16.45", align 1
  %71 = icmp ne i8 %70, 0
  br i1 %71, label %if.body4, label %if.else5

loop:                                             ; preds = %valid, %if.body
  %72 = load i32, ptr %"control value 16.37", align 1
  %73 = icmp eq i32 %72, 0
  %74 = zext i1 %73 to i8
  store i8 %74, ptr %"control value 16.39", align 1
  %75 = load i8, ptr %"control value 16.39", align 1
  %76 = icmp ne i8 %75, 0
  br i1 %76, label %if.body1, label %if.else2

loop.end:                                         ; preds = %if.body1
  %77 = load i64, ptr %"control value 16.38", align 1
  %78 = add i64 %77, 1
  store i64 %78, ptr %"control value 16.42", align 1
  %79 = load i64, ptr %"control value 16.34", align 1
  %80 = load i64, ptr %"control value 16.42", align 1
  %81 = and i64 %79, %80
  store i64 %81, ptr %"control value 16.43", align 1
  %82 = load i64, ptr %"control value 16.43", align 1
  %83 = icmp ne i64 %82, 0
  %84 = zext i1 %83 to i8
  store i8 %84, ptr %"control value 16.44", align 1
  %85 = load i8, ptr %"control value 16.44", align 1
  store i8 %85, ptr %"control value 16.33", align 1
  br label %if.end

if.body1:                                         ; preds = %loop
  br label %loop.end

if.else2:                                         ; preds = %loop
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %86 = load i64, ptr %"control value 16.38", align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %if.end3
  %87 = udiv i64 %86, 2
  store i64 %87, ptr %"control value 16.40", align 1
  %88 = load i64, ptr %"control value 16.40", align 1
  store i64 %88, ptr %"control value 16.38", align 1
  %89 = load i32, ptr %"control value 16.37", align 1
  %90 = sub i32 %89, 1
  store i32 %90, ptr %"control value 16.41", align 1
  %91 = load i32, ptr %"control value 16.41", align 1
  store i32 %91, ptr %"control value 16.37", align 1
  br label %loop

error:                                            ; preds = %if.end3
  call void @tower_trap(ptr @35, i32 30789)
  unreachable

if.body4:                                         ; preds = %if.end
  br i1 true, label %valid7, label %error8

if.else5:                                         ; preds = %if.end
  %92 = load i64, ptr %raw, align 1
  store i64 %92, ptr %"control value 16.52", align 1
  %93 = load i64, ptr %"control value 16.52", align 1
  store i64 %93, ptr %"control value 16.46", align 1
  br label %if.end6

if.end6:                                          ; preds = %valid7, %if.else5
  %94 = load i64, ptr %"control value 16.46", align 1
  store i64 %94, ptr %magnitude, align 1
  %95 = load i64, ptr %magnitude, align 1
  store i64 %95, ptr %"control value 16.53", align 1
  %96 = load i64, ptr %"control value 16.53", align 1
  %97 = icmp eq i64 %96, 0
  %98 = zext i1 %97 to i8
  store i8 %98, ptr %"control value 16.54", align 1
  %99 = load i8, ptr %"control value 16.54", align 1
  %100 = icmp ne i8 %99, 0
  br i1 %100, label %if.body9, label %if.else10

valid7:                                           ; preds = %if.body4
  store i64 0, ptr %"control value 16.47", align 1
  %101 = load i64, ptr %raw, align 1
  store i64 %101, ptr %"control value 16.48", align 1
  %102 = load i64, ptr %"control value 16.47", align 1
  %103 = load i64, ptr %"control value 16.48", align 1
  %104 = sub i64 %102, %103
  store i64 %104, ptr %"control value 16.49", align 1
  %105 = load i64, ptr %mask, align 1
  store i64 %105, ptr %"control value 16.50", align 1
  %106 = load i64, ptr %"control value 16.49", align 1
  %107 = load i64, ptr %"control value 16.50", align 1
  %108 = and i64 %106, %107
  store i64 %108, ptr %"control value 16.51", align 1
  %109 = load i64, ptr %"control value 16.51", align 1
  store i64 %109, ptr %"control value 16.46", align 1
  br label %if.end6

error8:                                           ; preds = %if.body4
  call void @tower_trap(ptr @36, i32 30789)
  unreachable

if.body9:                                         ; preds = %if.end6
  ret i64 0

if.else10:                                        ; preds = %if.end6
  br label %if.end11

if.end11:                                         ; preds = %if.else10
  store i32 0, ptr %exponent, align 1
  %110 = load i64, ptr %magnitude, align 1
  store i64 %110, ptr %"control value 16.55", align 1
  %111 = load i64, ptr %"control value 16.55", align 1
  store i64 %111, ptr %scan, align 1
  br label %loop12

loop12:                                           ; preds = %if.end16, %if.end11
  %112 = load i64, ptr %scan, align 1
  store i64 %112, ptr %"control value 16.56", align 1
  %113 = load i64, ptr %"control value 16.56", align 1
  %114 = icmp ugt i64 %113, 1
  %115 = zext i1 %114 to i8
  store i8 %115, ptr %"control value 16.57", align 1
  %116 = load i8, ptr %"control value 16.57", align 1
  store i8 %116, ptr %"control check 16.0", align 1
  %117 = load i8, ptr %"control check 16.0", align 1
  store i8 %117, ptr %"control value 16.58", align 1
  %118 = load i8, ptr %"control value 16.58", align 1
  %119 = icmp ne i8 %118, 0
  br i1 %119, label %if.body14, label %if.else15

loop.end13:                                       ; preds = %if.else15
  %120 = getelementptr i8, ptr %layout, i32 0
  %121 = load i32, ptr %120, align 1
  store i32 %121, ptr %"control value 16.70", align 1
  store i32 3, ptr %"control value 16.71", align 1
  %122 = load i32, ptr %"control value 16.70", align 1
  %123 = load i32, ptr %"control value 16.71", align 1
  %124 = add i32 %122, %123
  store i32 %124, ptr %"control value 16.72", align 1
  %125 = load i32, ptr %"control value 16.72", align 1
  store i32 %125, ptr %precision, align 1
  %126 = load i32, ptr %exponent, align 1
  store i32 %126, ptr %"control value 16.73", align 1
  %127 = load i32, ptr %precision, align 1
  store i32 %127, ptr %"control value 16.74", align 1
  %128 = load i32, ptr %"control value 16.73", align 1
  %129 = load i32, ptr %"control value 16.74", align 1
  %130 = icmp ugt i32 %128, %129
  %131 = zext i1 %130 to i8
  store i8 %131, ptr %"control value 16.75", align 1
  store i64 0, ptr %"control value 16.76", align 1
  %132 = load i8, ptr %"control value 16.75", align 1
  %133 = icmp ne i8 %132, 0
  br i1 %133, label %if.body24, label %if.else25

if.body14:                                        ; preds = %loop12
  store ptr %scan, ptr %"control value 16.59", align 1
  %134 = load ptr, ptr %"control value 16.59", align 1
  %135 = load i64, ptr %134, align 1
  store i64 %135, ptr %"control value 16.60", align 1
  store i32 1, ptr %"control value 16.61", align 1
  %136 = load i32, ptr %"control value 16.61", align 1
  store i32 %136, ptr %"control value 16.62", align 1
  %137 = load i64, ptr %"control value 16.60", align 1
  store i64 %137, ptr %"control value 16.63", align 1
  br label %loop17

if.else15:                                        ; preds = %loop12
  br label %loop.end13

if.end16:                                         ; preds = %loop.end18
  br label %loop12

loop17:                                           ; preds = %valid22, %if.body14
  %138 = load i32, ptr %"control value 16.62", align 1
  %139 = icmp eq i32 %138, 0
  %140 = zext i1 %139 to i8
  store i8 %140, ptr %"control value 16.64", align 1
  %141 = load i8, ptr %"control value 16.64", align 1
  %142 = icmp ne i8 %141, 0
  br i1 %142, label %if.body19, label %if.else20

loop.end18:                                       ; preds = %if.body19
  %143 = load ptr, ptr %"control value 16.59", align 1
  %144 = load i64, ptr %"control value 16.63", align 1
  store i64 %144, ptr %143, align 1
  store ptr %exponent, ptr %"control value 16.67", align 1
  %145 = load ptr, ptr %"control value 16.67", align 1
  %146 = load i32, ptr %145, align 1
  store i32 %146, ptr %"control value 16.68", align 1
  %147 = load i32, ptr %"control value 16.68", align 1
  %148 = add i32 %147, 1
  store i32 %148, ptr %"control value 16.69", align 1
  %149 = load ptr, ptr %"control value 16.67", align 1
  %150 = load i32, ptr %"control value 16.69", align 1
  store i32 %150, ptr %149, align 1
  br label %if.end16

if.body19:                                        ; preds = %loop17
  br label %loop.end18

if.else20:                                        ; preds = %loop17
  br label %if.end21

if.end21:                                         ; preds = %if.else20
  %151 = load i64, ptr %"control value 16.63", align 1
  br i1 true, label %valid22, label %error23

valid22:                                          ; preds = %if.end21
  %152 = udiv i64 %151, 2
  store i64 %152, ptr %"control value 16.65", align 1
  %153 = load i64, ptr %"control value 16.65", align 1
  store i64 %153, ptr %"control value 16.63", align 1
  %154 = load i32, ptr %"control value 16.62", align 1
  %155 = sub i32 %154, 1
  store i32 %155, ptr %"control value 16.66", align 1
  %156 = load i32, ptr %"control value 16.66", align 1
  store i32 %156, ptr %"control value 16.62", align 1
  br label %loop17

error23:                                          ; preds = %if.end21
  call void @tower_trap(ptr @37, i32 31134)
  unreachable

if.body24:                                        ; preds = %loop.end13
  %157 = load i64, ptr %magnitude, align 1
  store i64 %157, ptr %"control value 16.77", align 1
  %158 = load i32, ptr %exponent, align 1
  store i32 %158, ptr %"control value 16.78", align 1
  %159 = load i32, ptr %precision, align 1
  store i32 %159, ptr %"control value 16.79", align 1
  %160 = load i32, ptr %"control value 16.78", align 1
  %161 = load i32, ptr %"control value 16.79", align 1
  %162 = sub i32 %160, %161
  store i32 %162, ptr %"control value 16.80", align 1
  %163 = load i64, ptr %"control value 16.77", align 1
  %164 = load i32, ptr %"control value 16.80", align 1
  %165 = call i64 @tower.fn.float_shift_jam(i64 %163, i32 %164)
  store i64 %165, ptr %"control value 16.81", align 1
  %166 = load i64, ptr %"control value 16.81", align 1
  store i64 %166, ptr %"control value 16.76", align 1
  br label %if.end26

if.else25:                                        ; preds = %loop.end13
  %167 = load i64, ptr %magnitude, align 1
  store i64 %167, ptr %"control value 16.82", align 1
  %168 = load i32, ptr %precision, align 1
  store i32 %168, ptr %"control value 16.83", align 1
  %169 = load i32, ptr %exponent, align 1
  store i32 %169, ptr %"control value 16.84", align 1
  %170 = load i32, ptr %"control value 16.83", align 1
  %171 = load i32, ptr %"control value 16.84", align 1
  %172 = sub i32 %170, %171
  store i32 %172, ptr %"control value 16.85", align 1
  %173 = load i32, ptr %"control value 16.85", align 1
  %174 = and i32 %173, 63
  store i32 %174, ptr %"control value 16.86", align 1
  %175 = load i32, ptr %"control value 16.86", align 1
  store i32 %175, ptr %"control value 16.87", align 1
  %176 = load i64, ptr %"control value 16.82", align 1
  store i64 %176, ptr %"control value 16.88", align 1
  br label %loop27

if.end26:                                         ; preds = %loop.end28, %if.body24
  %177 = load i64, ptr %"control value 16.76", align 1
  store i64 %177, ptr %extended, align 1
  %178 = load i8, ptr %negative, align 1
  store i8 %178, ptr %"control value 16.92", align 1
  %179 = load i32, ptr %exponent, align 1
  store i32 %179, ptr %"control value 16.93", align 1
  %180 = load i32, ptr %"control value 16.93", align 1
  %181 = zext i32 %180 to i64
  %182 = icmp ule i64 %181, 2147483647
  %183 = and i1 true, %182
  br i1 %183, label %valid32, label %error33

loop27:                                           ; preds = %if.end31, %if.else25
  %184 = load i32, ptr %"control value 16.87", align 1
  %185 = icmp eq i32 %184, 0
  %186 = zext i1 %185 to i8
  store i8 %186, ptr %"control value 16.89", align 1
  %187 = load i8, ptr %"control value 16.89", align 1
  %188 = icmp ne i8 %187, 0
  br i1 %188, label %if.body29, label %if.else30

loop.end28:                                       ; preds = %if.body29
  %189 = load i64, ptr %"control value 16.88", align 1
  store i64 %189, ptr %"control value 16.76", align 1
  br label %if.end26

if.body29:                                        ; preds = %loop27
  br label %loop.end28

if.else30:                                        ; preds = %loop27
  br label %if.end31

if.end31:                                         ; preds = %if.else30
  %190 = load i64, ptr %"control value 16.88", align 1
  %191 = mul i64 %190, 2
  store i64 %191, ptr %"control value 16.90", align 1
  %192 = load i64, ptr %"control value 16.90", align 1
  store i64 %192, ptr %"control value 16.88", align 1
  %193 = load i32, ptr %"control value 16.87", align 1
  %194 = sub i32 %193, 1
  store i32 %194, ptr %"control value 16.91", align 1
  %195 = load i32, ptr %"control value 16.91", align 1
  store i32 %195, ptr %"control value 16.87", align 1
  br label %loop27

valid32:                                          ; preds = %if.end26
  store i32 %180, ptr %"control value 16.94", align 1
  %196 = load i64, ptr %extended, align 1
  store i64 %196, ptr %"control value 16.95", align 1
  store ptr %"control value 16.96", ptr %"control value 16.97", align 1
  store ptr %layout, ptr %"control value 16.98", align 1
  %197 = load ptr, ptr %"control value 16.97", align 1
  store ptr %197, ptr %"control value 16.99", align 1
  %198 = load ptr, ptr %"control value 16.99", align 1
  %199 = getelementptr i8, ptr %198, i32 0
  store ptr %199, ptr %"control value 16.100", align 1
  %200 = load ptr, ptr %"control value 16.98", align 1
  store ptr %200, ptr %"control value 16.101", align 1
  %201 = load ptr, ptr %"control value 16.101", align 1
  %202 = getelementptr i8, ptr %201, i32 0
  store ptr %202, ptr %"control value 16.102", align 1
  %203 = load ptr, ptr %"control value 16.102", align 1
  %204 = load i32, ptr %203, align 1
  store i32 %204, ptr %"control value 16.103", align 1
  %205 = load ptr, ptr %"control value 16.100", align 1
  %206 = load i32, ptr %"control value 16.103", align 1
  store i32 %206, ptr %205, align 1
  %207 = load ptr, ptr %"control value 16.97", align 1
  store ptr %207, ptr %"control value 16.104", align 1
  %208 = load ptr, ptr %"control value 16.104", align 1
  %209 = getelementptr i8, ptr %208, i32 4
  store ptr %209, ptr %"control value 16.105", align 1
  %210 = load ptr, ptr %"control value 16.98", align 1
  store ptr %210, ptr %"control value 16.106", align 1
  %211 = load ptr, ptr %"control value 16.106", align 1
  %212 = getelementptr i8, ptr %211, i32 4
  store ptr %212, ptr %"control value 16.107", align 1
  %213 = load ptr, ptr %"control value 16.107", align 1
  %214 = load i32, ptr %213, align 1
  store i32 %214, ptr %"control value 16.108", align 1
  %215 = load ptr, ptr %"control value 16.105", align 1
  %216 = load i32, ptr %"control value 16.108", align 1
  store i32 %216, ptr %215, align 1
  %217 = load ptr, ptr %"control value 16.97", align 1
  store ptr %217, ptr %"control value 16.109", align 1
  %218 = load ptr, ptr %"control value 16.109", align 1
  %219 = getelementptr i8, ptr %218, i32 8
  store ptr %219, ptr %"control value 16.110", align 1
  %220 = load ptr, ptr %"control value 16.98", align 1
  store ptr %220, ptr %"control value 16.111", align 1
  %221 = load ptr, ptr %"control value 16.111", align 1
  %222 = getelementptr i8, ptr %221, i32 8
  store ptr %222, ptr %"control value 16.112", align 1
  %223 = load ptr, ptr %"control value 16.112", align 1
  %224 = load i64, ptr %223, align 1
  store i64 %224, ptr %"control value 16.113", align 1
  %225 = load ptr, ptr %"control value 16.110", align 1
  %226 = load i64, ptr %"control value 16.113", align 1
  store i64 %226, ptr %225, align 1
  %227 = load ptr, ptr %"control value 16.97", align 1
  store ptr %227, ptr %"control value 16.114", align 1
  %228 = load ptr, ptr %"control value 16.114", align 1
  %229 = getelementptr i8, ptr %228, i32 16
  store ptr %229, ptr %"control value 16.115", align 1
  %230 = load ptr, ptr %"control value 16.98", align 1
  store ptr %230, ptr %"control value 16.116", align 1
  %231 = load ptr, ptr %"control value 16.116", align 1
  %232 = getelementptr i8, ptr %231, i32 16
  store ptr %232, ptr %"control value 16.117", align 1
  %233 = load ptr, ptr %"control value 16.117", align 1
  %234 = load i64, ptr %233, align 1
  store i64 %234, ptr %"control value 16.118", align 1
  %235 = load ptr, ptr %"control value 16.115", align 1
  %236 = load i64, ptr %"control value 16.118", align 1
  store i64 %236, ptr %235, align 1
  store ptr %"control value 16.96", ptr %"control value 16.119", align 1
  %237 = load i8, ptr %"control value 16.92", align 1
  %238 = load i32, ptr %"control value 16.94", align 1
  %239 = load i64, ptr %"control value 16.95", align 1
  %240 = load ptr, ptr %"control value 16.119", align 1
  %241 = call i64 @tower.fn.float_pack(i8 zeroext %237, i32 %238, i64 %239, ptr %240)
  store i64 %241, ptr %"control value 16.120", align 1
  %242 = load i64, ptr %"control value 16.120", align 1
  ret i64 %242

error33:                                          ; preds = %if.end26
  call void @tower_trap(ptr @38, i32 30789)
  unreachable
}

define internal i64 @tower.fn.tower_float_convert(i64 %0, i32 %1, i32 %2) {
entry:
  %raw = alloca i64, align 8
  %source_width = alloca i32, align 4
  %width = alloca i32, align 4
  %source = alloca [24 x i8], align 8
  %layout = alloca [24 x i8], align 8
  %value = alloca [24 x i8], align 8
  %precision = alloca i32, align 4
  %extended = alloca i64, align 8
  %"control value 17.0" = alloca ptr, align 4
  %"control value 17.1" = alloca [24 x i8], align 8
  %"control value 17.2" = alloca i32, align 4
  %"control value 17.3" = alloca ptr, align 4
  %"control value 17.4" = alloca ptr, align 4
  %"control value 17.5" = alloca ptr, align 4
  %"control value 17.6" = alloca ptr, align 4
  %"control value 17.7" = alloca ptr, align 4
  %"control value 17.8" = alloca ptr, align 4
  %"control value 17.9" = alloca ptr, align 4
  %"control value 17.10" = alloca i32, align 4
  %"control value 17.11" = alloca ptr, align 4
  %"control value 17.12" = alloca ptr, align 4
  %"control value 17.13" = alloca ptr, align 4
  %"control value 17.14" = alloca ptr, align 4
  %"control value 17.15" = alloca i32, align 4
  %"control value 17.16" = alloca ptr, align 4
  %"control value 17.17" = alloca ptr, align 4
  %"control value 17.18" = alloca ptr, align 4
  %"control value 17.19" = alloca ptr, align 4
  %"control value 17.20" = alloca i64, align 8
  %"control value 17.21" = alloca ptr, align 4
  %"control value 17.22" = alloca ptr, align 4
  %"control value 17.23" = alloca ptr, align 4
  %"control value 17.24" = alloca ptr, align 4
  %"control value 17.25" = alloca i64, align 8
  %"control value 17.26" = alloca ptr, align 4
  %"control value 17.27" = alloca [24 x i8], align 8
  %"control value 17.28" = alloca i32, align 4
  %"control value 17.29" = alloca ptr, align 4
  %"control value 17.30" = alloca ptr, align 4
  %"control value 17.31" = alloca ptr, align 4
  %"control value 17.32" = alloca ptr, align 4
  %"control value 17.33" = alloca ptr, align 4
  %"control value 17.34" = alloca ptr, align 4
  %"control value 17.35" = alloca ptr, align 4
  %"control value 17.36" = alloca i32, align 4
  %"control value 17.37" = alloca ptr, align 4
  %"control value 17.38" = alloca ptr, align 4
  %"control value 17.39" = alloca ptr, align 4
  %"control value 17.40" = alloca ptr, align 4
  %"control value 17.41" = alloca i32, align 4
  %"control value 17.42" = alloca ptr, align 4
  %"control value 17.43" = alloca ptr, align 4
  %"control value 17.44" = alloca ptr, align 4
  %"control value 17.45" = alloca ptr, align 4
  %"control value 17.46" = alloca i64, align 8
  %"control value 17.47" = alloca ptr, align 4
  %"control value 17.48" = alloca ptr, align 4
  %"control value 17.49" = alloca ptr, align 4
  %"control value 17.50" = alloca ptr, align 4
  %"control value 17.51" = alloca i64, align 8
  %"control value 17.52" = alloca ptr, align 4
  %"control value 17.53" = alloca [24 x i8], align 8
  %"control value 17.54" = alloca i64, align 8
  %"control value 17.55" = alloca [24 x i8], align 8
  %"control value 17.56" = alloca ptr, align 4
  %"control value 17.57" = alloca ptr, align 4
  %"control value 17.58" = alloca ptr, align 4
  %"control value 17.59" = alloca ptr, align 4
  %"control value 17.60" = alloca ptr, align 4
  %"control value 17.61" = alloca ptr, align 4
  %"control value 17.62" = alloca i32, align 4
  %"control value 17.63" = alloca ptr, align 4
  %"control value 17.64" = alloca ptr, align 4
  %"control value 17.65" = alloca ptr, align 4
  %"control value 17.66" = alloca ptr, align 4
  %"control value 17.67" = alloca i32, align 4
  %"control value 17.68" = alloca ptr, align 4
  %"control value 17.69" = alloca ptr, align 4
  %"control value 17.70" = alloca ptr, align 4
  %"control value 17.71" = alloca ptr, align 4
  %"control value 17.72" = alloca i64, align 8
  %"control value 17.73" = alloca ptr, align 4
  %"control value 17.74" = alloca ptr, align 4
  %"control value 17.75" = alloca ptr, align 4
  %"control value 17.76" = alloca ptr, align 4
  %"control value 17.77" = alloca i64, align 8
  %"control value 17.78" = alloca ptr, align 4
  %"control value 17.79" = alloca ptr, align 4
  %"control value 17.80" = alloca ptr, align 4
  %"control value 17.81" = alloca ptr, align 4
  %"control value 17.82" = alloca ptr, align 4
  %"control value 17.83" = alloca ptr, align 4
  %"control value 17.84" = alloca ptr, align 4
  %"control value 17.85" = alloca ptr, align 4
  %"control value 17.86" = alloca i8, align 1
  %"control value 17.87" = alloca ptr, align 4
  %"control value 17.88" = alloca ptr, align 4
  %"control value 17.89" = alloca ptr, align 4
  %"control value 17.90" = alloca ptr, align 4
  %"control value 17.91" = alloca i32, align 4
  %"control value 17.92" = alloca ptr, align 4
  %"control value 17.93" = alloca ptr, align 4
  %"control value 17.94" = alloca ptr, align 4
  %"control value 17.95" = alloca ptr, align 4
  %"control value 17.96" = alloca i64, align 8
  %"control value 17.97" = alloca ptr, align 4
  %"control value 17.98" = alloca ptr, align 4
  %"control value 17.99" = alloca ptr, align 4
  %"control value 17.100" = alloca ptr, align 4
  %"control value 17.101" = alloca i32, align 4
  %"control value 17.102" = alloca i32, align 4
  %"control value 17.103" = alloca i8, align 1
  %"control value 17.104" = alloca [24 x i8], align 8
  %"control value 17.105" = alloca ptr, align 4
  %"control value 17.106" = alloca ptr, align 4
  %"control value 17.107" = alloca ptr, align 4
  %"control value 17.108" = alloca ptr, align 4
  %"control value 17.109" = alloca ptr, align 4
  %"control value 17.110" = alloca ptr, align 4
  %"control value 17.111" = alloca i32, align 4
  %"control value 17.112" = alloca ptr, align 4
  %"control value 17.113" = alloca ptr, align 4
  %"control value 17.114" = alloca ptr, align 4
  %"control value 17.115" = alloca ptr, align 4
  %"control value 17.116" = alloca i32, align 4
  %"control value 17.117" = alloca ptr, align 4
  %"control value 17.118" = alloca ptr, align 4
  %"control value 17.119" = alloca ptr, align 4
  %"control value 17.120" = alloca ptr, align 4
  %"control value 17.121" = alloca i64, align 8
  %"control value 17.122" = alloca ptr, align 4
  %"control value 17.123" = alloca ptr, align 4
  %"control value 17.124" = alloca ptr, align 4
  %"control value 17.125" = alloca ptr, align 4
  %"control value 17.126" = alloca i64, align 8
  %"control value 17.127" = alloca ptr, align 4
  %"control value 17.128" = alloca i64, align 8
  %"control value 17.129" = alloca i32, align 4
  %"control value 17.130" = alloca i8, align 1
  %"control value 17.131" = alloca i64, align 8
  %"control value 17.132" = alloca i8, align 1
  %"control value 17.133" = alloca [24 x i8], align 8
  %"control value 17.134" = alloca ptr, align 4
  %"control value 17.135" = alloca ptr, align 4
  %"control value 17.136" = alloca ptr, align 4
  %"control value 17.137" = alloca ptr, align 4
  %"control value 17.138" = alloca ptr, align 4
  %"control value 17.139" = alloca ptr, align 4
  %"control value 17.140" = alloca i32, align 4
  %"control value 17.141" = alloca ptr, align 4
  %"control value 17.142" = alloca ptr, align 4
  %"control value 17.143" = alloca ptr, align 4
  %"control value 17.144" = alloca ptr, align 4
  %"control value 17.145" = alloca i32, align 4
  %"control value 17.146" = alloca ptr, align 4
  %"control value 17.147" = alloca ptr, align 4
  %"control value 17.148" = alloca ptr, align 4
  %"control value 17.149" = alloca ptr, align 4
  %"control value 17.150" = alloca i64, align 8
  %"control value 17.151" = alloca ptr, align 4
  %"control value 17.152" = alloca ptr, align 4
  %"control value 17.153" = alloca ptr, align 4
  %"control value 17.154" = alloca ptr, align 4
  %"control value 17.155" = alloca i64, align 8
  %"control value 17.156" = alloca ptr, align 4
  %"control value 17.157" = alloca i64, align 8
  %"control value 17.158" = alloca i32, align 4
  %"control value 17.159" = alloca i8, align 1
  %"control value 17.160" = alloca i8, align 1
  %"control value 17.161" = alloca [24 x i8], align 8
  %"control value 17.162" = alloca ptr, align 4
  %"control value 17.163" = alloca ptr, align 4
  %"control value 17.164" = alloca ptr, align 4
  %"control value 17.165" = alloca ptr, align 4
  %"control value 17.166" = alloca ptr, align 4
  %"control value 17.167" = alloca ptr, align 4
  %"control value 17.168" = alloca i32, align 4
  %"control value 17.169" = alloca ptr, align 4
  %"control value 17.170" = alloca ptr, align 4
  %"control value 17.171" = alloca ptr, align 4
  %"control value 17.172" = alloca ptr, align 4
  %"control value 17.173" = alloca i32, align 4
  %"control value 17.174" = alloca ptr, align 4
  %"control value 17.175" = alloca ptr, align 4
  %"control value 17.176" = alloca ptr, align 4
  %"control value 17.177" = alloca ptr, align 4
  %"control value 17.178" = alloca i64, align 8
  %"control value 17.179" = alloca ptr, align 4
  %"control value 17.180" = alloca ptr, align 4
  %"control value 17.181" = alloca ptr, align 4
  %"control value 17.182" = alloca ptr, align 4
  %"control value 17.183" = alloca i64, align 8
  %"control value 17.184" = alloca ptr, align 4
  %"control value 17.185" = alloca i64, align 8
  %"control value 17.186" = alloca i32, align 4
  %"control value 17.187" = alloca i32, align 4
  %"control value 17.188" = alloca i32, align 4
  %"control value 17.189" = alloca i32, align 4
  %"control value 17.190" = alloca i32, align 4
  %"control value 17.191" = alloca i8, align 1
  %"control value 17.192" = alloca i64, align 8
  %"control value 17.193" = alloca i64, align 8
  %"control value 17.194" = alloca i32, align 4
  %"control value 17.195" = alloca i32, align 4
  %"control value 17.196" = alloca i32, align 4
  %"control value 17.197" = alloca i64, align 8
  %"control value 17.198" = alloca i64, align 8
  %"control value 17.199" = alloca i32, align 4
  %"control value 17.200" = alloca i32, align 4
  %"control value 17.201" = alloca i32, align 4
  %"control value 17.202" = alloca i32, align 4
  %"control value 17.203" = alloca i32, align 4
  %"control value 17.204" = alloca i64, align 8
  %"control value 17.205" = alloca i8, align 1
  %"control value 17.206" = alloca i64, align 8
  %"control value 17.207" = alloca i32, align 4
  %"control value 17.208" = alloca i8, align 1
  %"control value 17.209" = alloca i32, align 4
  %"control value 17.210" = alloca i64, align 8
  %"control value 17.211" = alloca [24 x i8], align 8
  %"control value 17.212" = alloca ptr, align 4
  %"control value 17.213" = alloca ptr, align 4
  %"control value 17.214" = alloca ptr, align 4
  %"control value 17.215" = alloca ptr, align 4
  %"control value 17.216" = alloca ptr, align 4
  %"control value 17.217" = alloca ptr, align 4
  %"control value 17.218" = alloca i32, align 4
  %"control value 17.219" = alloca ptr, align 4
  %"control value 17.220" = alloca ptr, align 4
  %"control value 17.221" = alloca ptr, align 4
  %"control value 17.222" = alloca ptr, align 4
  %"control value 17.223" = alloca i32, align 4
  %"control value 17.224" = alloca ptr, align 4
  %"control value 17.225" = alloca ptr, align 4
  %"control value 17.226" = alloca ptr, align 4
  %"control value 17.227" = alloca ptr, align 4
  %"control value 17.228" = alloca i64, align 8
  %"control value 17.229" = alloca ptr, align 4
  %"control value 17.230" = alloca ptr, align 4
  %"control value 17.231" = alloca ptr, align 4
  %"control value 17.232" = alloca ptr, align 4
  %"control value 17.233" = alloca i64, align 8
  %"control value 17.234" = alloca ptr, align 4
  %"control value 17.235" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %source_width, align 1
  store i32 %2, ptr %width, align 1
  store ptr %source, ptr %"control value 17.0", align 1
  %3 = load i32, ptr %source_width, align 1
  store i32 %3, ptr %"control value 17.2", align 1
  store ptr %"control value 17.1", ptr %"control value 17.3", align 1
  %4 = load i32, ptr %"control value 17.2", align 1
  %5 = load ptr, ptr %"control value 17.3", align 1
  call void @tower.fn.float_layout(i32 %4, ptr %5)
  %6 = load ptr, ptr %"control value 17.0", align 1
  store ptr %6, ptr %"control value 17.4", align 1
  store ptr %"control value 17.1", ptr %"control value 17.5", align 1
  %7 = load ptr, ptr %"control value 17.4", align 1
  store ptr %7, ptr %"control value 17.6", align 1
  %8 = load ptr, ptr %"control value 17.6", align 1
  %9 = getelementptr i8, ptr %8, i32 0
  store ptr %9, ptr %"control value 17.7", align 1
  %10 = load ptr, ptr %"control value 17.5", align 1
  store ptr %10, ptr %"control value 17.8", align 1
  %11 = load ptr, ptr %"control value 17.8", align 1
  %12 = getelementptr i8, ptr %11, i32 0
  store ptr %12, ptr %"control value 17.9", align 1
  %13 = load ptr, ptr %"control value 17.9", align 1
  %14 = load i32, ptr %13, align 1
  store i32 %14, ptr %"control value 17.10", align 1
  %15 = load ptr, ptr %"control value 17.7", align 1
  %16 = load i32, ptr %"control value 17.10", align 1
  store i32 %16, ptr %15, align 1
  %17 = load ptr, ptr %"control value 17.4", align 1
  store ptr %17, ptr %"control value 17.11", align 1
  %18 = load ptr, ptr %"control value 17.11", align 1
  %19 = getelementptr i8, ptr %18, i32 4
  store ptr %19, ptr %"control value 17.12", align 1
  %20 = load ptr, ptr %"control value 17.5", align 1
  store ptr %20, ptr %"control value 17.13", align 1
  %21 = load ptr, ptr %"control value 17.13", align 1
  %22 = getelementptr i8, ptr %21, i32 4
  store ptr %22, ptr %"control value 17.14", align 1
  %23 = load ptr, ptr %"control value 17.14", align 1
  %24 = load i32, ptr %23, align 1
  store i32 %24, ptr %"control value 17.15", align 1
  %25 = load ptr, ptr %"control value 17.12", align 1
  %26 = load i32, ptr %"control value 17.15", align 1
  store i32 %26, ptr %25, align 1
  %27 = load ptr, ptr %"control value 17.4", align 1
  store ptr %27, ptr %"control value 17.16", align 1
  %28 = load ptr, ptr %"control value 17.16", align 1
  %29 = getelementptr i8, ptr %28, i32 8
  store ptr %29, ptr %"control value 17.17", align 1
  %30 = load ptr, ptr %"control value 17.5", align 1
  store ptr %30, ptr %"control value 17.18", align 1
  %31 = load ptr, ptr %"control value 17.18", align 1
  %32 = getelementptr i8, ptr %31, i32 8
  store ptr %32, ptr %"control value 17.19", align 1
  %33 = load ptr, ptr %"control value 17.19", align 1
  %34 = load i64, ptr %33, align 1
  store i64 %34, ptr %"control value 17.20", align 1
  %35 = load ptr, ptr %"control value 17.17", align 1
  %36 = load i64, ptr %"control value 17.20", align 1
  store i64 %36, ptr %35, align 1
  %37 = load ptr, ptr %"control value 17.4", align 1
  store ptr %37, ptr %"control value 17.21", align 1
  %38 = load ptr, ptr %"control value 17.21", align 1
  %39 = getelementptr i8, ptr %38, i32 16
  store ptr %39, ptr %"control value 17.22", align 1
  %40 = load ptr, ptr %"control value 17.5", align 1
  store ptr %40, ptr %"control value 17.23", align 1
  %41 = load ptr, ptr %"control value 17.23", align 1
  %42 = getelementptr i8, ptr %41, i32 16
  store ptr %42, ptr %"control value 17.24", align 1
  %43 = load ptr, ptr %"control value 17.24", align 1
  %44 = load i64, ptr %43, align 1
  store i64 %44, ptr %"control value 17.25", align 1
  %45 = load ptr, ptr %"control value 17.22", align 1
  %46 = load i64, ptr %"control value 17.25", align 1
  store i64 %46, ptr %45, align 1
  store ptr %layout, ptr %"control value 17.26", align 1
  %47 = load i32, ptr %width, align 1
  store i32 %47, ptr %"control value 17.28", align 1
  store ptr %"control value 17.27", ptr %"control value 17.29", align 1
  %48 = load i32, ptr %"control value 17.28", align 1
  %49 = load ptr, ptr %"control value 17.29", align 1
  call void @tower.fn.float_layout(i32 %48, ptr %49)
  %50 = load ptr, ptr %"control value 17.26", align 1
  store ptr %50, ptr %"control value 17.30", align 1
  store ptr %"control value 17.27", ptr %"control value 17.31", align 1
  %51 = load ptr, ptr %"control value 17.30", align 1
  store ptr %51, ptr %"control value 17.32", align 1
  %52 = load ptr, ptr %"control value 17.32", align 1
  %53 = getelementptr i8, ptr %52, i32 0
  store ptr %53, ptr %"control value 17.33", align 1
  %54 = load ptr, ptr %"control value 17.31", align 1
  store ptr %54, ptr %"control value 17.34", align 1
  %55 = load ptr, ptr %"control value 17.34", align 1
  %56 = getelementptr i8, ptr %55, i32 0
  store ptr %56, ptr %"control value 17.35", align 1
  %57 = load ptr, ptr %"control value 17.35", align 1
  %58 = load i32, ptr %57, align 1
  store i32 %58, ptr %"control value 17.36", align 1
  %59 = load ptr, ptr %"control value 17.33", align 1
  %60 = load i32, ptr %"control value 17.36", align 1
  store i32 %60, ptr %59, align 1
  %61 = load ptr, ptr %"control value 17.30", align 1
  store ptr %61, ptr %"control value 17.37", align 1
  %62 = load ptr, ptr %"control value 17.37", align 1
  %63 = getelementptr i8, ptr %62, i32 4
  store ptr %63, ptr %"control value 17.38", align 1
  %64 = load ptr, ptr %"control value 17.31", align 1
  store ptr %64, ptr %"control value 17.39", align 1
  %65 = load ptr, ptr %"control value 17.39", align 1
  %66 = getelementptr i8, ptr %65, i32 4
  store ptr %66, ptr %"control value 17.40", align 1
  %67 = load ptr, ptr %"control value 17.40", align 1
  %68 = load i32, ptr %67, align 1
  store i32 %68, ptr %"control value 17.41", align 1
  %69 = load ptr, ptr %"control value 17.38", align 1
  %70 = load i32, ptr %"control value 17.41", align 1
  store i32 %70, ptr %69, align 1
  %71 = load ptr, ptr %"control value 17.30", align 1
  store ptr %71, ptr %"control value 17.42", align 1
  %72 = load ptr, ptr %"control value 17.42", align 1
  %73 = getelementptr i8, ptr %72, i32 8
  store ptr %73, ptr %"control value 17.43", align 1
  %74 = load ptr, ptr %"control value 17.31", align 1
  store ptr %74, ptr %"control value 17.44", align 1
  %75 = load ptr, ptr %"control value 17.44", align 1
  %76 = getelementptr i8, ptr %75, i32 8
  store ptr %76, ptr %"control value 17.45", align 1
  %77 = load ptr, ptr %"control value 17.45", align 1
  %78 = load i64, ptr %77, align 1
  store i64 %78, ptr %"control value 17.46", align 1
  %79 = load ptr, ptr %"control value 17.43", align 1
  %80 = load i64, ptr %"control value 17.46", align 1
  store i64 %80, ptr %79, align 1
  %81 = load ptr, ptr %"control value 17.30", align 1
  store ptr %81, ptr %"control value 17.47", align 1
  %82 = load ptr, ptr %"control value 17.47", align 1
  %83 = getelementptr i8, ptr %82, i32 16
  store ptr %83, ptr %"control value 17.48", align 1
  %84 = load ptr, ptr %"control value 17.31", align 1
  store ptr %84, ptr %"control value 17.49", align 1
  %85 = load ptr, ptr %"control value 17.49", align 1
  %86 = getelementptr i8, ptr %85, i32 16
  store ptr %86, ptr %"control value 17.50", align 1
  %87 = load ptr, ptr %"control value 17.50", align 1
  %88 = load i64, ptr %87, align 1
  store i64 %88, ptr %"control value 17.51", align 1
  %89 = load ptr, ptr %"control value 17.48", align 1
  %90 = load i64, ptr %"control value 17.51", align 1
  store i64 %90, ptr %89, align 1
  store ptr %value, ptr %"control value 17.52", align 1
  %91 = load i64, ptr %raw, align 1
  store i64 %91, ptr %"control value 17.54", align 1
  store ptr %"control value 17.55", ptr %"control value 17.56", align 1
  store ptr %source, ptr %"control value 17.57", align 1
  %92 = load ptr, ptr %"control value 17.56", align 1
  store ptr %92, ptr %"control value 17.58", align 1
  %93 = load ptr, ptr %"control value 17.58", align 1
  %94 = getelementptr i8, ptr %93, i32 0
  store ptr %94, ptr %"control value 17.59", align 1
  %95 = load ptr, ptr %"control value 17.57", align 1
  store ptr %95, ptr %"control value 17.60", align 1
  %96 = load ptr, ptr %"control value 17.60", align 1
  %97 = getelementptr i8, ptr %96, i32 0
  store ptr %97, ptr %"control value 17.61", align 1
  %98 = load ptr, ptr %"control value 17.61", align 1
  %99 = load i32, ptr %98, align 1
  store i32 %99, ptr %"control value 17.62", align 1
  %100 = load ptr, ptr %"control value 17.59", align 1
  %101 = load i32, ptr %"control value 17.62", align 1
  store i32 %101, ptr %100, align 1
  %102 = load ptr, ptr %"control value 17.56", align 1
  store ptr %102, ptr %"control value 17.63", align 1
  %103 = load ptr, ptr %"control value 17.63", align 1
  %104 = getelementptr i8, ptr %103, i32 4
  store ptr %104, ptr %"control value 17.64", align 1
  %105 = load ptr, ptr %"control value 17.57", align 1
  store ptr %105, ptr %"control value 17.65", align 1
  %106 = load ptr, ptr %"control value 17.65", align 1
  %107 = getelementptr i8, ptr %106, i32 4
  store ptr %107, ptr %"control value 17.66", align 1
  %108 = load ptr, ptr %"control value 17.66", align 1
  %109 = load i32, ptr %108, align 1
  store i32 %109, ptr %"control value 17.67", align 1
  %110 = load ptr, ptr %"control value 17.64", align 1
  %111 = load i32, ptr %"control value 17.67", align 1
  store i32 %111, ptr %110, align 1
  %112 = load ptr, ptr %"control value 17.56", align 1
  store ptr %112, ptr %"control value 17.68", align 1
  %113 = load ptr, ptr %"control value 17.68", align 1
  %114 = getelementptr i8, ptr %113, i32 8
  store ptr %114, ptr %"control value 17.69", align 1
  %115 = load ptr, ptr %"control value 17.57", align 1
  store ptr %115, ptr %"control value 17.70", align 1
  %116 = load ptr, ptr %"control value 17.70", align 1
  %117 = getelementptr i8, ptr %116, i32 8
  store ptr %117, ptr %"control value 17.71", align 1
  %118 = load ptr, ptr %"control value 17.71", align 1
  %119 = load i64, ptr %118, align 1
  store i64 %119, ptr %"control value 17.72", align 1
  %120 = load ptr, ptr %"control value 17.69", align 1
  %121 = load i64, ptr %"control value 17.72", align 1
  store i64 %121, ptr %120, align 1
  %122 = load ptr, ptr %"control value 17.56", align 1
  store ptr %122, ptr %"control value 17.73", align 1
  %123 = load ptr, ptr %"control value 17.73", align 1
  %124 = getelementptr i8, ptr %123, i32 16
  store ptr %124, ptr %"control value 17.74", align 1
  %125 = load ptr, ptr %"control value 17.57", align 1
  store ptr %125, ptr %"control value 17.75", align 1
  %126 = load ptr, ptr %"control value 17.75", align 1
  %127 = getelementptr i8, ptr %126, i32 16
  store ptr %127, ptr %"control value 17.76", align 1
  %128 = load ptr, ptr %"control value 17.76", align 1
  %129 = load i64, ptr %128, align 1
  store i64 %129, ptr %"control value 17.77", align 1
  %130 = load ptr, ptr %"control value 17.74", align 1
  %131 = load i64, ptr %"control value 17.77", align 1
  store i64 %131, ptr %130, align 1
  store ptr %"control value 17.55", ptr %"control value 17.78", align 1
  store ptr %"control value 17.53", ptr %"control value 17.79", align 1
  %132 = load i64, ptr %"control value 17.54", align 1
  %133 = load ptr, ptr %"control value 17.78", align 1
  %134 = load ptr, ptr %"control value 17.79", align 1
  call void @tower.fn.float_unpack(i64 %132, ptr %133, ptr %134)
  %135 = load ptr, ptr %"control value 17.52", align 1
  store ptr %135, ptr %"control value 17.80", align 1
  store ptr %"control value 17.53", ptr %"control value 17.81", align 1
  %136 = load ptr, ptr %"control value 17.80", align 1
  store ptr %136, ptr %"control value 17.82", align 1
  %137 = load ptr, ptr %"control value 17.82", align 1
  %138 = getelementptr i8, ptr %137, i32 0
  store ptr %138, ptr %"control value 17.83", align 1
  %139 = load ptr, ptr %"control value 17.81", align 1
  store ptr %139, ptr %"control value 17.84", align 1
  %140 = load ptr, ptr %"control value 17.84", align 1
  %141 = getelementptr i8, ptr %140, i32 0
  store ptr %141, ptr %"control value 17.85", align 1
  %142 = load ptr, ptr %"control value 17.85", align 1
  %143 = load i8, ptr %142, align 1
  store i8 %143, ptr %"control value 17.86", align 1
  %144 = load ptr, ptr %"control value 17.83", align 1
  %145 = load i8, ptr %"control value 17.86", align 1
  store i8 %145, ptr %144, align 1
  %146 = load ptr, ptr %"control value 17.80", align 1
  store ptr %146, ptr %"control value 17.87", align 1
  %147 = load ptr, ptr %"control value 17.87", align 1
  %148 = getelementptr i8, ptr %147, i32 4
  store ptr %148, ptr %"control value 17.88", align 1
  %149 = load ptr, ptr %"control value 17.81", align 1
  store ptr %149, ptr %"control value 17.89", align 1
  %150 = load ptr, ptr %"control value 17.89", align 1
  %151 = getelementptr i8, ptr %150, i32 4
  store ptr %151, ptr %"control value 17.90", align 1
  %152 = load ptr, ptr %"control value 17.90", align 1
  %153 = load i32, ptr %152, align 1
  store i32 %153, ptr %"control value 17.91", align 1
  %154 = load ptr, ptr %"control value 17.88", align 1
  %155 = load i32, ptr %"control value 17.91", align 1
  store i32 %155, ptr %154, align 1
  %156 = load ptr, ptr %"control value 17.80", align 1
  store ptr %156, ptr %"control value 17.92", align 1
  %157 = load ptr, ptr %"control value 17.92", align 1
  %158 = getelementptr i8, ptr %157, i32 8
  store ptr %158, ptr %"control value 17.93", align 1
  %159 = load ptr, ptr %"control value 17.81", align 1
  store ptr %159, ptr %"control value 17.94", align 1
  %160 = load ptr, ptr %"control value 17.94", align 1
  %161 = getelementptr i8, ptr %160, i32 8
  store ptr %161, ptr %"control value 17.95", align 1
  %162 = load ptr, ptr %"control value 17.95", align 1
  %163 = load i64, ptr %162, align 1
  store i64 %163, ptr %"control value 17.96", align 1
  %164 = load ptr, ptr %"control value 17.93", align 1
  %165 = load i64, ptr %"control value 17.96", align 1
  store i64 %165, ptr %164, align 1
  %166 = load ptr, ptr %"control value 17.80", align 1
  store ptr %166, ptr %"control value 17.97", align 1
  %167 = load ptr, ptr %"control value 17.97", align 1
  %168 = getelementptr i8, ptr %167, i32 16
  store ptr %168, ptr %"control value 17.98", align 1
  %169 = load ptr, ptr %"control value 17.81", align 1
  store ptr %169, ptr %"control value 17.99", align 1
  %170 = load ptr, ptr %"control value 17.99", align 1
  %171 = getelementptr i8, ptr %170, i32 16
  store ptr %171, ptr %"control value 17.100", align 1
  %172 = load ptr, ptr %"control value 17.100", align 1
  %173 = load i32, ptr %172, align 1
  store i32 %173, ptr %"control value 17.101", align 1
  %174 = load ptr, ptr %"control value 17.98", align 1
  %175 = load i32, ptr %"control value 17.101", align 1
  store i32 %175, ptr %174, align 1
  %176 = getelementptr i8, ptr %value, i32 4
  %177 = load i32, ptr %176, align 1
  store i32 %177, ptr %"control value 17.102", align 1
  %178 = load i32, ptr %"control value 17.102", align 1
  %179 = icmp eq i32 %178, 3
  %180 = zext i1 %179 to i8
  store i8 %180, ptr %"control value 17.103", align 1
  %181 = load i8, ptr %"control value 17.103", align 1
  %182 = icmp ne i8 %181, 0
  br i1 %182, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  store ptr %"control value 17.104", ptr %"control value 17.105", align 1
  store ptr %layout, ptr %"control value 17.106", align 1
  %183 = load ptr, ptr %"control value 17.105", align 1
  store ptr %183, ptr %"control value 17.107", align 1
  %184 = load ptr, ptr %"control value 17.107", align 1
  %185 = getelementptr i8, ptr %184, i32 0
  store ptr %185, ptr %"control value 17.108", align 1
  %186 = load ptr, ptr %"control value 17.106", align 1
  store ptr %186, ptr %"control value 17.109", align 1
  %187 = load ptr, ptr %"control value 17.109", align 1
  %188 = getelementptr i8, ptr %187, i32 0
  store ptr %188, ptr %"control value 17.110", align 1
  %189 = load ptr, ptr %"control value 17.110", align 1
  %190 = load i32, ptr %189, align 1
  store i32 %190, ptr %"control value 17.111", align 1
  %191 = load ptr, ptr %"control value 17.108", align 1
  %192 = load i32, ptr %"control value 17.111", align 1
  store i32 %192, ptr %191, align 1
  %193 = load ptr, ptr %"control value 17.105", align 1
  store ptr %193, ptr %"control value 17.112", align 1
  %194 = load ptr, ptr %"control value 17.112", align 1
  %195 = getelementptr i8, ptr %194, i32 4
  store ptr %195, ptr %"control value 17.113", align 1
  %196 = load ptr, ptr %"control value 17.106", align 1
  store ptr %196, ptr %"control value 17.114", align 1
  %197 = load ptr, ptr %"control value 17.114", align 1
  %198 = getelementptr i8, ptr %197, i32 4
  store ptr %198, ptr %"control value 17.115", align 1
  %199 = load ptr, ptr %"control value 17.115", align 1
  %200 = load i32, ptr %199, align 1
  store i32 %200, ptr %"control value 17.116", align 1
  %201 = load ptr, ptr %"control value 17.113", align 1
  %202 = load i32, ptr %"control value 17.116", align 1
  store i32 %202, ptr %201, align 1
  %203 = load ptr, ptr %"control value 17.105", align 1
  store ptr %203, ptr %"control value 17.117", align 1
  %204 = load ptr, ptr %"control value 17.117", align 1
  %205 = getelementptr i8, ptr %204, i32 8
  store ptr %205, ptr %"control value 17.118", align 1
  %206 = load ptr, ptr %"control value 17.106", align 1
  store ptr %206, ptr %"control value 17.119", align 1
  %207 = load ptr, ptr %"control value 17.119", align 1
  %208 = getelementptr i8, ptr %207, i32 8
  store ptr %208, ptr %"control value 17.120", align 1
  %209 = load ptr, ptr %"control value 17.120", align 1
  %210 = load i64, ptr %209, align 1
  store i64 %210, ptr %"control value 17.121", align 1
  %211 = load ptr, ptr %"control value 17.118", align 1
  %212 = load i64, ptr %"control value 17.121", align 1
  store i64 %212, ptr %211, align 1
  %213 = load ptr, ptr %"control value 17.105", align 1
  store ptr %213, ptr %"control value 17.122", align 1
  %214 = load ptr, ptr %"control value 17.122", align 1
  %215 = getelementptr i8, ptr %214, i32 16
  store ptr %215, ptr %"control value 17.123", align 1
  %216 = load ptr, ptr %"control value 17.106", align 1
  store ptr %216, ptr %"control value 17.124", align 1
  %217 = load ptr, ptr %"control value 17.124", align 1
  %218 = getelementptr i8, ptr %217, i32 16
  store ptr %218, ptr %"control value 17.125", align 1
  %219 = load ptr, ptr %"control value 17.125", align 1
  %220 = load i64, ptr %219, align 1
  store i64 %220, ptr %"control value 17.126", align 1
  %221 = load ptr, ptr %"control value 17.123", align 1
  %222 = load i64, ptr %"control value 17.126", align 1
  store i64 %222, ptr %221, align 1
  store ptr %"control value 17.104", ptr %"control value 17.127", align 1
  %223 = load ptr, ptr %"control value 17.127", align 1
  %224 = call i64 @tower.fn.float_nan(ptr %223)
  store i64 %224, ptr %"control value 17.128", align 1
  %225 = load i64, ptr %"control value 17.128", align 1
  ret i64 %225

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %226 = getelementptr i8, ptr %value, i32 4
  %227 = load i32, ptr %226, align 1
  store i32 %227, ptr %"control value 17.129", align 1
  %228 = load i32, ptr %"control value 17.129", align 1
  %229 = icmp eq i32 %228, 2
  %230 = zext i1 %229 to i8
  store i8 %230, ptr %"control value 17.130", align 1
  %231 = load i8, ptr %"control value 17.130", align 1
  %232 = icmp ne i8 %231, 0
  br i1 %232, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  %233 = getelementptr i8, ptr %layout, i32 16
  %234 = load i64, ptr %233, align 1
  store i64 %234, ptr %"control value 17.131", align 1
  %235 = getelementptr i8, ptr %value, i32 0
  %236 = load i8, ptr %235, align 1
  store i8 %236, ptr %"control value 17.132", align 1
  store ptr %"control value 17.133", ptr %"control value 17.134", align 1
  store ptr %layout, ptr %"control value 17.135", align 1
  %237 = load ptr, ptr %"control value 17.134", align 1
  store ptr %237, ptr %"control value 17.136", align 1
  %238 = load ptr, ptr %"control value 17.136", align 1
  %239 = getelementptr i8, ptr %238, i32 0
  store ptr %239, ptr %"control value 17.137", align 1
  %240 = load ptr, ptr %"control value 17.135", align 1
  store ptr %240, ptr %"control value 17.138", align 1
  %241 = load ptr, ptr %"control value 17.138", align 1
  %242 = getelementptr i8, ptr %241, i32 0
  store ptr %242, ptr %"control value 17.139", align 1
  %243 = load ptr, ptr %"control value 17.139", align 1
  %244 = load i32, ptr %243, align 1
  store i32 %244, ptr %"control value 17.140", align 1
  %245 = load ptr, ptr %"control value 17.137", align 1
  %246 = load i32, ptr %"control value 17.140", align 1
  store i32 %246, ptr %245, align 1
  %247 = load ptr, ptr %"control value 17.134", align 1
  store ptr %247, ptr %"control value 17.141", align 1
  %248 = load ptr, ptr %"control value 17.141", align 1
  %249 = getelementptr i8, ptr %248, i32 4
  store ptr %249, ptr %"control value 17.142", align 1
  %250 = load ptr, ptr %"control value 17.135", align 1
  store ptr %250, ptr %"control value 17.143", align 1
  %251 = load ptr, ptr %"control value 17.143", align 1
  %252 = getelementptr i8, ptr %251, i32 4
  store ptr %252, ptr %"control value 17.144", align 1
  %253 = load ptr, ptr %"control value 17.144", align 1
  %254 = load i32, ptr %253, align 1
  store i32 %254, ptr %"control value 17.145", align 1
  %255 = load ptr, ptr %"control value 17.142", align 1
  %256 = load i32, ptr %"control value 17.145", align 1
  store i32 %256, ptr %255, align 1
  %257 = load ptr, ptr %"control value 17.134", align 1
  store ptr %257, ptr %"control value 17.146", align 1
  %258 = load ptr, ptr %"control value 17.146", align 1
  %259 = getelementptr i8, ptr %258, i32 8
  store ptr %259, ptr %"control value 17.147", align 1
  %260 = load ptr, ptr %"control value 17.135", align 1
  store ptr %260, ptr %"control value 17.148", align 1
  %261 = load ptr, ptr %"control value 17.148", align 1
  %262 = getelementptr i8, ptr %261, i32 8
  store ptr %262, ptr %"control value 17.149", align 1
  %263 = load ptr, ptr %"control value 17.149", align 1
  %264 = load i64, ptr %263, align 1
  store i64 %264, ptr %"control value 17.150", align 1
  %265 = load ptr, ptr %"control value 17.147", align 1
  %266 = load i64, ptr %"control value 17.150", align 1
  store i64 %266, ptr %265, align 1
  %267 = load ptr, ptr %"control value 17.134", align 1
  store ptr %267, ptr %"control value 17.151", align 1
  %268 = load ptr, ptr %"control value 17.151", align 1
  %269 = getelementptr i8, ptr %268, i32 16
  store ptr %269, ptr %"control value 17.152", align 1
  %270 = load ptr, ptr %"control value 17.135", align 1
  store ptr %270, ptr %"control value 17.153", align 1
  %271 = load ptr, ptr %"control value 17.153", align 1
  %272 = getelementptr i8, ptr %271, i32 16
  store ptr %272, ptr %"control value 17.154", align 1
  %273 = load ptr, ptr %"control value 17.154", align 1
  %274 = load i64, ptr %273, align 1
  store i64 %274, ptr %"control value 17.155", align 1
  %275 = load ptr, ptr %"control value 17.152", align 1
  %276 = load i64, ptr %"control value 17.155", align 1
  store i64 %276, ptr %275, align 1
  store ptr %"control value 17.133", ptr %"control value 17.156", align 1
  %277 = load i64, ptr %"control value 17.131", align 1
  %278 = load i8, ptr %"control value 17.132", align 1
  %279 = load ptr, ptr %"control value 17.156", align 1
  %280 = call i64 @tower.fn.float_signed(i64 %277, i8 zeroext %278, ptr %279)
  store i64 %280, ptr %"control value 17.157", align 1
  %281 = load i64, ptr %"control value 17.157", align 1
  ret i64 %281

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %282 = getelementptr i8, ptr %value, i32 4
  %283 = load i32, ptr %282, align 1
  store i32 %283, ptr %"control value 17.158", align 1
  %284 = load i32, ptr %"control value 17.158", align 1
  %285 = icmp eq i32 %284, 0
  %286 = zext i1 %285 to i8
  store i8 %286, ptr %"control value 17.159", align 1
  %287 = load i8, ptr %"control value 17.159", align 1
  %288 = icmp ne i8 %287, 0
  br i1 %288, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %289 = getelementptr i8, ptr %value, i32 0
  %290 = load i8, ptr %289, align 1
  store i8 %290, ptr %"control value 17.160", align 1
  store ptr %"control value 17.161", ptr %"control value 17.162", align 1
  store ptr %layout, ptr %"control value 17.163", align 1
  %291 = load ptr, ptr %"control value 17.162", align 1
  store ptr %291, ptr %"control value 17.164", align 1
  %292 = load ptr, ptr %"control value 17.164", align 1
  %293 = getelementptr i8, ptr %292, i32 0
  store ptr %293, ptr %"control value 17.165", align 1
  %294 = load ptr, ptr %"control value 17.163", align 1
  store ptr %294, ptr %"control value 17.166", align 1
  %295 = load ptr, ptr %"control value 17.166", align 1
  %296 = getelementptr i8, ptr %295, i32 0
  store ptr %296, ptr %"control value 17.167", align 1
  %297 = load ptr, ptr %"control value 17.167", align 1
  %298 = load i32, ptr %297, align 1
  store i32 %298, ptr %"control value 17.168", align 1
  %299 = load ptr, ptr %"control value 17.165", align 1
  %300 = load i32, ptr %"control value 17.168", align 1
  store i32 %300, ptr %299, align 1
  %301 = load ptr, ptr %"control value 17.162", align 1
  store ptr %301, ptr %"control value 17.169", align 1
  %302 = load ptr, ptr %"control value 17.169", align 1
  %303 = getelementptr i8, ptr %302, i32 4
  store ptr %303, ptr %"control value 17.170", align 1
  %304 = load ptr, ptr %"control value 17.163", align 1
  store ptr %304, ptr %"control value 17.171", align 1
  %305 = load ptr, ptr %"control value 17.171", align 1
  %306 = getelementptr i8, ptr %305, i32 4
  store ptr %306, ptr %"control value 17.172", align 1
  %307 = load ptr, ptr %"control value 17.172", align 1
  %308 = load i32, ptr %307, align 1
  store i32 %308, ptr %"control value 17.173", align 1
  %309 = load ptr, ptr %"control value 17.170", align 1
  %310 = load i32, ptr %"control value 17.173", align 1
  store i32 %310, ptr %309, align 1
  %311 = load ptr, ptr %"control value 17.162", align 1
  store ptr %311, ptr %"control value 17.174", align 1
  %312 = load ptr, ptr %"control value 17.174", align 1
  %313 = getelementptr i8, ptr %312, i32 8
  store ptr %313, ptr %"control value 17.175", align 1
  %314 = load ptr, ptr %"control value 17.163", align 1
  store ptr %314, ptr %"control value 17.176", align 1
  %315 = load ptr, ptr %"control value 17.176", align 1
  %316 = getelementptr i8, ptr %315, i32 8
  store ptr %316, ptr %"control value 17.177", align 1
  %317 = load ptr, ptr %"control value 17.177", align 1
  %318 = load i64, ptr %317, align 1
  store i64 %318, ptr %"control value 17.178", align 1
  %319 = load ptr, ptr %"control value 17.175", align 1
  %320 = load i64, ptr %"control value 17.178", align 1
  store i64 %320, ptr %319, align 1
  %321 = load ptr, ptr %"control value 17.162", align 1
  store ptr %321, ptr %"control value 17.179", align 1
  %322 = load ptr, ptr %"control value 17.179", align 1
  %323 = getelementptr i8, ptr %322, i32 16
  store ptr %323, ptr %"control value 17.180", align 1
  %324 = load ptr, ptr %"control value 17.163", align 1
  store ptr %324, ptr %"control value 17.181", align 1
  %325 = load ptr, ptr %"control value 17.181", align 1
  %326 = getelementptr i8, ptr %325, i32 16
  store ptr %326, ptr %"control value 17.182", align 1
  %327 = load ptr, ptr %"control value 17.182", align 1
  %328 = load i64, ptr %327, align 1
  store i64 %328, ptr %"control value 17.183", align 1
  %329 = load ptr, ptr %"control value 17.180", align 1
  %330 = load i64, ptr %"control value 17.183", align 1
  store i64 %330, ptr %329, align 1
  store ptr %"control value 17.161", ptr %"control value 17.184", align 1
  %331 = load i8, ptr %"control value 17.160", align 1
  %332 = load ptr, ptr %"control value 17.184", align 1
  %333 = call i64 @tower.fn.float_signed(i64 0, i8 zeroext %331, ptr %332)
  store i64 %333, ptr %"control value 17.185", align 1
  %334 = load i64, ptr %"control value 17.185", align 1
  ret i64 %334

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %335 = getelementptr i8, ptr %layout, i32 0
  %336 = load i32, ptr %335, align 1
  store i32 %336, ptr %"control value 17.186", align 1
  store i32 3, ptr %"control value 17.187", align 1
  %337 = load i32, ptr %"control value 17.186", align 1
  %338 = load i32, ptr %"control value 17.187", align 1
  %339 = add i32 %337, %338
  store i32 %339, ptr %"control value 17.188", align 1
  %340 = load i32, ptr %"control value 17.188", align 1
  store i32 %340, ptr %precision, align 1
  %341 = getelementptr i8, ptr %source, i32 0
  %342 = load i32, ptr %341, align 1
  store i32 %342, ptr %"control value 17.189", align 1
  %343 = load i32, ptr %precision, align 1
  store i32 %343, ptr %"control value 17.190", align 1
  %344 = load i32, ptr %"control value 17.189", align 1
  %345 = load i32, ptr %"control value 17.190", align 1
  %346 = icmp ugt i32 %344, %345
  %347 = zext i1 %346 to i8
  store i8 %347, ptr %"control value 17.191", align 1
  store i64 0, ptr %"control value 17.192", align 1
  %348 = load i8, ptr %"control value 17.191", align 1
  %349 = icmp ne i8 %348, 0
  br i1 %349, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %350 = getelementptr i8, ptr %value, i32 8
  %351 = load i64, ptr %350, align 1
  store i64 %351, ptr %"control value 17.193", align 1
  %352 = getelementptr i8, ptr %source, i32 0
  %353 = load i32, ptr %352, align 1
  store i32 %353, ptr %"control value 17.194", align 1
  %354 = load i32, ptr %precision, align 1
  store i32 %354, ptr %"control value 17.195", align 1
  %355 = load i32, ptr %"control value 17.194", align 1
  %356 = load i32, ptr %"control value 17.195", align 1
  %357 = sub i32 %355, %356
  store i32 %357, ptr %"control value 17.196", align 1
  %358 = load i64, ptr %"control value 17.193", align 1
  %359 = load i32, ptr %"control value 17.196", align 1
  %360 = call i64 @tower.fn.float_shift_jam(i64 %358, i32 %359)
  store i64 %360, ptr %"control value 17.197", align 1
  %361 = load i64, ptr %"control value 17.197", align 1
  store i64 %361, ptr %"control value 17.192", align 1
  br label %if.end9

if.else8:                                         ; preds = %if.end6
  %362 = getelementptr i8, ptr %value, i32 8
  %363 = load i64, ptr %362, align 1
  store i64 %363, ptr %"control value 17.198", align 1
  %364 = load i32, ptr %precision, align 1
  store i32 %364, ptr %"control value 17.199", align 1
  %365 = getelementptr i8, ptr %source, i32 0
  %366 = load i32, ptr %365, align 1
  store i32 %366, ptr %"control value 17.200", align 1
  %367 = load i32, ptr %"control value 17.199", align 1
  %368 = load i32, ptr %"control value 17.200", align 1
  %369 = sub i32 %367, %368
  store i32 %369, ptr %"control value 17.201", align 1
  %370 = load i32, ptr %"control value 17.201", align 1
  %371 = and i32 %370, 63
  store i32 %371, ptr %"control value 17.202", align 1
  %372 = load i32, ptr %"control value 17.202", align 1
  store i32 %372, ptr %"control value 17.203", align 1
  %373 = load i64, ptr %"control value 17.198", align 1
  store i64 %373, ptr %"control value 17.204", align 1
  br label %loop

if.end9:                                          ; preds = %loop.end, %if.body7
  %374 = load i64, ptr %"control value 17.192", align 1
  store i64 %374, ptr %extended, align 1
  %375 = getelementptr i8, ptr %value, i32 0
  %376 = load i8, ptr %375, align 1
  store i8 %376, ptr %"control value 17.208", align 1
  %377 = getelementptr i8, ptr %value, i32 16
  %378 = load i32, ptr %377, align 1
  store i32 %378, ptr %"control value 17.209", align 1
  %379 = load i64, ptr %extended, align 1
  store i64 %379, ptr %"control value 17.210", align 1
  store ptr %"control value 17.211", ptr %"control value 17.212", align 1
  store ptr %layout, ptr %"control value 17.213", align 1
  %380 = load ptr, ptr %"control value 17.212", align 1
  store ptr %380, ptr %"control value 17.214", align 1
  %381 = load ptr, ptr %"control value 17.214", align 1
  %382 = getelementptr i8, ptr %381, i32 0
  store ptr %382, ptr %"control value 17.215", align 1
  %383 = load ptr, ptr %"control value 17.213", align 1
  store ptr %383, ptr %"control value 17.216", align 1
  %384 = load ptr, ptr %"control value 17.216", align 1
  %385 = getelementptr i8, ptr %384, i32 0
  store ptr %385, ptr %"control value 17.217", align 1
  %386 = load ptr, ptr %"control value 17.217", align 1
  %387 = load i32, ptr %386, align 1
  store i32 %387, ptr %"control value 17.218", align 1
  %388 = load ptr, ptr %"control value 17.215", align 1
  %389 = load i32, ptr %"control value 17.218", align 1
  store i32 %389, ptr %388, align 1
  %390 = load ptr, ptr %"control value 17.212", align 1
  store ptr %390, ptr %"control value 17.219", align 1
  %391 = load ptr, ptr %"control value 17.219", align 1
  %392 = getelementptr i8, ptr %391, i32 4
  store ptr %392, ptr %"control value 17.220", align 1
  %393 = load ptr, ptr %"control value 17.213", align 1
  store ptr %393, ptr %"control value 17.221", align 1
  %394 = load ptr, ptr %"control value 17.221", align 1
  %395 = getelementptr i8, ptr %394, i32 4
  store ptr %395, ptr %"control value 17.222", align 1
  %396 = load ptr, ptr %"control value 17.222", align 1
  %397 = load i32, ptr %396, align 1
  store i32 %397, ptr %"control value 17.223", align 1
  %398 = load ptr, ptr %"control value 17.220", align 1
  %399 = load i32, ptr %"control value 17.223", align 1
  store i32 %399, ptr %398, align 1
  %400 = load ptr, ptr %"control value 17.212", align 1
  store ptr %400, ptr %"control value 17.224", align 1
  %401 = load ptr, ptr %"control value 17.224", align 1
  %402 = getelementptr i8, ptr %401, i32 8
  store ptr %402, ptr %"control value 17.225", align 1
  %403 = load ptr, ptr %"control value 17.213", align 1
  store ptr %403, ptr %"control value 17.226", align 1
  %404 = load ptr, ptr %"control value 17.226", align 1
  %405 = getelementptr i8, ptr %404, i32 8
  store ptr %405, ptr %"control value 17.227", align 1
  %406 = load ptr, ptr %"control value 17.227", align 1
  %407 = load i64, ptr %406, align 1
  store i64 %407, ptr %"control value 17.228", align 1
  %408 = load ptr, ptr %"control value 17.225", align 1
  %409 = load i64, ptr %"control value 17.228", align 1
  store i64 %409, ptr %408, align 1
  %410 = load ptr, ptr %"control value 17.212", align 1
  store ptr %410, ptr %"control value 17.229", align 1
  %411 = load ptr, ptr %"control value 17.229", align 1
  %412 = getelementptr i8, ptr %411, i32 16
  store ptr %412, ptr %"control value 17.230", align 1
  %413 = load ptr, ptr %"control value 17.213", align 1
  store ptr %413, ptr %"control value 17.231", align 1
  %414 = load ptr, ptr %"control value 17.231", align 1
  %415 = getelementptr i8, ptr %414, i32 16
  store ptr %415, ptr %"control value 17.232", align 1
  %416 = load ptr, ptr %"control value 17.232", align 1
  %417 = load i64, ptr %416, align 1
  store i64 %417, ptr %"control value 17.233", align 1
  %418 = load ptr, ptr %"control value 17.230", align 1
  %419 = load i64, ptr %"control value 17.233", align 1
  store i64 %419, ptr %418, align 1
  store ptr %"control value 17.211", ptr %"control value 17.234", align 1
  %420 = load i8, ptr %"control value 17.208", align 1
  %421 = load i32, ptr %"control value 17.209", align 1
  %422 = load i64, ptr %"control value 17.210", align 1
  %423 = load ptr, ptr %"control value 17.234", align 1
  %424 = call i64 @tower.fn.float_pack(i8 zeroext %420, i32 %421, i64 %422, ptr %423)
  store i64 %424, ptr %"control value 17.235", align 1
  %425 = load i64, ptr %"control value 17.235", align 1
  ret i64 %425

loop:                                             ; preds = %if.end12, %if.else8
  %426 = load i32, ptr %"control value 17.203", align 1
  %427 = icmp eq i32 %426, 0
  %428 = zext i1 %427 to i8
  store i8 %428, ptr %"control value 17.205", align 1
  %429 = load i8, ptr %"control value 17.205", align 1
  %430 = icmp ne i8 %429, 0
  br i1 %430, label %if.body10, label %if.else11

loop.end:                                         ; preds = %if.body10
  %431 = load i64, ptr %"control value 17.204", align 1
  store i64 %431, ptr %"control value 17.192", align 1
  br label %if.end9

if.body10:                                        ; preds = %loop
  br label %loop.end

if.else11:                                        ; preds = %loop
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %432 = load i64, ptr %"control value 17.204", align 1
  %433 = mul i64 %432, 2
  store i64 %433, ptr %"control value 17.206", align 1
  %434 = load i64, ptr %"control value 17.206", align 1
  store i64 %434, ptr %"control value 17.204", align 1
  %435 = load i32, ptr %"control value 17.203", align 1
  %436 = sub i32 %435, 1
  store i32 %436, ptr %"control value 17.207", align 1
  %437 = load i32, ptr %"control value 17.207", align 1
  store i32 %437, ptr %"control value 17.203", align 1
  br label %loop
}

define internal i64 @tower.fn.tower_float_to_integer(i64 %0, i32 %1, i32 %2, i8 zeroext %3, ptr %4) {
entry:
  %raw = alloca i64, align 8
  %width = alloca i32, align 4
  %integer_width = alloca i32, align 4
  %signed = alloca i8, align 1
  %ok = alloca ptr, align 4
  %layout = alloca [24 x i8], align 8
  %value = alloca [24 x i8], align 8
  %magnitude = alloca i64, align 8
  %exponent = alloca i32, align 4
  %mask = alloca i64, align 8
  %limit = alloca i64, align 8
  %"control value 18.0" = alloca ptr, align 4
  %"control value 18.1" = alloca ptr, align 4
  %"control value 18.2" = alloca [24 x i8], align 8
  %"control value 18.3" = alloca i32, align 4
  %"control value 18.4" = alloca ptr, align 4
  %"control value 18.5" = alloca ptr, align 4
  %"control value 18.6" = alloca ptr, align 4
  %"control value 18.7" = alloca ptr, align 4
  %"control value 18.8" = alloca ptr, align 4
  %"control value 18.9" = alloca ptr, align 4
  %"control value 18.10" = alloca ptr, align 4
  %"control value 18.11" = alloca i32, align 4
  %"control value 18.12" = alloca ptr, align 4
  %"control value 18.13" = alloca ptr, align 4
  %"control value 18.14" = alloca ptr, align 4
  %"control value 18.15" = alloca ptr, align 4
  %"control value 18.16" = alloca i32, align 4
  %"control value 18.17" = alloca ptr, align 4
  %"control value 18.18" = alloca ptr, align 4
  %"control value 18.19" = alloca ptr, align 4
  %"control value 18.20" = alloca ptr, align 4
  %"control value 18.21" = alloca i64, align 8
  %"control value 18.22" = alloca ptr, align 4
  %"control value 18.23" = alloca ptr, align 4
  %"control value 18.24" = alloca ptr, align 4
  %"control value 18.25" = alloca ptr, align 4
  %"control value 18.26" = alloca i64, align 8
  %"control value 18.27" = alloca ptr, align 4
  %"control value 18.28" = alloca [24 x i8], align 8
  %"control value 18.29" = alloca i64, align 8
  %"control value 18.30" = alloca [24 x i8], align 8
  %"control value 18.31" = alloca ptr, align 4
  %"control value 18.32" = alloca ptr, align 4
  %"control value 18.33" = alloca ptr, align 4
  %"control value 18.34" = alloca ptr, align 4
  %"control value 18.35" = alloca ptr, align 4
  %"control value 18.36" = alloca ptr, align 4
  %"control value 18.37" = alloca i32, align 4
  %"control value 18.38" = alloca ptr, align 4
  %"control value 18.39" = alloca ptr, align 4
  %"control value 18.40" = alloca ptr, align 4
  %"control value 18.41" = alloca ptr, align 4
  %"control value 18.42" = alloca i32, align 4
  %"control value 18.43" = alloca ptr, align 4
  %"control value 18.44" = alloca ptr, align 4
  %"control value 18.45" = alloca ptr, align 4
  %"control value 18.46" = alloca ptr, align 4
  %"control value 18.47" = alloca i64, align 8
  %"control value 18.48" = alloca ptr, align 4
  %"control value 18.49" = alloca ptr, align 4
  %"control value 18.50" = alloca ptr, align 4
  %"control value 18.51" = alloca ptr, align 4
  %"control value 18.52" = alloca i64, align 8
  %"control value 18.53" = alloca ptr, align 4
  %"control value 18.54" = alloca ptr, align 4
  %"control value 18.55" = alloca ptr, align 4
  %"control value 18.56" = alloca ptr, align 4
  %"control value 18.57" = alloca ptr, align 4
  %"control value 18.58" = alloca ptr, align 4
  %"control value 18.59" = alloca ptr, align 4
  %"control value 18.60" = alloca ptr, align 4
  %"control value 18.61" = alloca i8, align 1
  %"control value 18.62" = alloca ptr, align 4
  %"control value 18.63" = alloca ptr, align 4
  %"control value 18.64" = alloca ptr, align 4
  %"control value 18.65" = alloca ptr, align 4
  %"control value 18.66" = alloca i32, align 4
  %"control value 18.67" = alloca ptr, align 4
  %"control value 18.68" = alloca ptr, align 4
  %"control value 18.69" = alloca ptr, align 4
  %"control value 18.70" = alloca ptr, align 4
  %"control value 18.71" = alloca i64, align 8
  %"control value 18.72" = alloca ptr, align 4
  %"control value 18.73" = alloca ptr, align 4
  %"control value 18.74" = alloca ptr, align 4
  %"control value 18.75" = alloca ptr, align 4
  %"control value 18.76" = alloca i32, align 4
  %"control value 18.77" = alloca i32, align 4
  %"control value 18.78" = alloca i8, align 1
  %"control value 18.79" = alloca i8, align 1
  %"control value 18.80" = alloca i32, align 4
  %"control value 18.81" = alloca i8, align 1
  %"control value 18.82" = alloca i32, align 4
  %"control value 18.83" = alloca i8, align 1
  %"control value 18.84" = alloca i8, align 1
  %"control value 18.85" = alloca i32, align 4
  %"control value 18.86" = alloca i8, align 1
  %"control value 18.87" = alloca i32, align 4
  %"control value 18.88" = alloca i32, align 4
  %"control value 18.89" = alloca i32, align 4
  %"control value 18.90" = alloca i8, align 1
  %"control value 18.91" = alloca i32, align 4
  %"control value 18.92" = alloca i32, align 4
  %"control value 18.93" = alloca ptr, align 4
  %"control value 18.94" = alloca i32, align 4
  %"control value 18.95" = alloca i32, align 4
  %"control value 18.96" = alloca i8, align 1
  %"control value 18.97" = alloca i64, align 8
  %"control value 18.98" = alloca i64, align 8
  %"control value 18.99" = alloca i32, align 4
  %"control value 18.100" = alloca i32, align 4
  %"control value 18.101" = alloca i32, align 4
  %"control value 18.102" = alloca i32, align 4
  %"control value 18.103" = alloca i32, align 4
  %"control value 18.104" = alloca i64, align 8
  %"control value 18.105" = alloca i8, align 1
  %"control value 18.106" = alloca i64, align 8
  %"control value 18.107" = alloca i32, align 4
  %"control value 18.108" = alloca i64, align 8
  %"control value 18.109" = alloca i32, align 4
  %"control value 18.110" = alloca i32, align 4
  %"control value 18.111" = alloca i32, align 4
  %"control value 18.112" = alloca i32, align 4
  %"control value 18.113" = alloca i32, align 4
  %"control value 18.114" = alloca i64, align 8
  %"control value 18.115" = alloca i8, align 1
  %"control value 18.116" = alloca i64, align 8
  %"control value 18.117" = alloca i32, align 4
  %"control value 18.118" = alloca i32, align 4
  %"control value 18.119" = alloca i64, align 8
  %"control value 18.120" = alloca i8, align 1
  %"control value 18.121" = alloca i64, align 8
  %"control value 18.122" = alloca i64, align 8
  %"control value 18.123" = alloca i32, align 4
  %"control value 18.124" = alloca i32, align 4
  %"control value 18.125" = alloca i64, align 8
  %"control value 18.126" = alloca i8, align 1
  %"control value 18.127" = alloca i64, align 8
  %"control value 18.128" = alloca i32, align 4
  %"control value 18.129" = alloca i8, align 1
  %"control value 18.130" = alloca i64, align 8
  %"control value 18.131" = alloca i64, align 8
  %"control value 18.132" = alloca i64, align 8
  %"control value 18.133" = alloca i64, align 8
  %"control value 18.134" = alloca i64, align 8
  %"control value 18.135" = alloca i8, align 1
  %"control value 18.136" = alloca i8, align 1
  %"control value 18.137" = alloca i8, align 1
  %"control value 18.138" = alloca i8, align 1
  %"control value 18.139" = alloca i8, align 1
  %"control value 18.140" = alloca i8, align 1
  %"control value 18.141" = alloca i8, align 1
  %"control value 18.142" = alloca i64, align 8
  %"control value 18.143" = alloca i8, align 1
  %"control value 18.144" = alloca ptr, align 4
  %"control value 18.145" = alloca i8, align 1
  %"control value 18.146" = alloca i64, align 8
  %"control value 18.147" = alloca i64, align 8
  %"control value 18.148" = alloca i64, align 8
  %"control value 18.149" = alloca i64, align 8
  %"control value 18.150" = alloca i64, align 8
  %"control value 18.151" = alloca i64, align 8
  %"control value 18.152" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %width, align 1
  store i32 %2, ptr %integer_width, align 1
  store i8 %3, ptr %signed, align 1
  store ptr %4, ptr %ok, align 1
  %5 = load ptr, ptr %ok, align 1
  store ptr %5, ptr %"control value 18.0", align 1
  %6 = load ptr, ptr %"control value 18.0", align 1
  store i8 0, ptr %6, align 1
  store ptr %layout, ptr %"control value 18.1", align 1
  %7 = load i32, ptr %width, align 1
  store i32 %7, ptr %"control value 18.3", align 1
  store ptr %"control value 18.2", ptr %"control value 18.4", align 1
  %8 = load i32, ptr %"control value 18.3", align 1
  %9 = load ptr, ptr %"control value 18.4", align 1
  call void @tower.fn.float_layout(i32 %8, ptr %9)
  %10 = load ptr, ptr %"control value 18.1", align 1
  store ptr %10, ptr %"control value 18.5", align 1
  store ptr %"control value 18.2", ptr %"control value 18.6", align 1
  %11 = load ptr, ptr %"control value 18.5", align 1
  store ptr %11, ptr %"control value 18.7", align 1
  %12 = load ptr, ptr %"control value 18.7", align 1
  %13 = getelementptr i8, ptr %12, i32 0
  store ptr %13, ptr %"control value 18.8", align 1
  %14 = load ptr, ptr %"control value 18.6", align 1
  store ptr %14, ptr %"control value 18.9", align 1
  %15 = load ptr, ptr %"control value 18.9", align 1
  %16 = getelementptr i8, ptr %15, i32 0
  store ptr %16, ptr %"control value 18.10", align 1
  %17 = load ptr, ptr %"control value 18.10", align 1
  %18 = load i32, ptr %17, align 1
  store i32 %18, ptr %"control value 18.11", align 1
  %19 = load ptr, ptr %"control value 18.8", align 1
  %20 = load i32, ptr %"control value 18.11", align 1
  store i32 %20, ptr %19, align 1
  %21 = load ptr, ptr %"control value 18.5", align 1
  store ptr %21, ptr %"control value 18.12", align 1
  %22 = load ptr, ptr %"control value 18.12", align 1
  %23 = getelementptr i8, ptr %22, i32 4
  store ptr %23, ptr %"control value 18.13", align 1
  %24 = load ptr, ptr %"control value 18.6", align 1
  store ptr %24, ptr %"control value 18.14", align 1
  %25 = load ptr, ptr %"control value 18.14", align 1
  %26 = getelementptr i8, ptr %25, i32 4
  store ptr %26, ptr %"control value 18.15", align 1
  %27 = load ptr, ptr %"control value 18.15", align 1
  %28 = load i32, ptr %27, align 1
  store i32 %28, ptr %"control value 18.16", align 1
  %29 = load ptr, ptr %"control value 18.13", align 1
  %30 = load i32, ptr %"control value 18.16", align 1
  store i32 %30, ptr %29, align 1
  %31 = load ptr, ptr %"control value 18.5", align 1
  store ptr %31, ptr %"control value 18.17", align 1
  %32 = load ptr, ptr %"control value 18.17", align 1
  %33 = getelementptr i8, ptr %32, i32 8
  store ptr %33, ptr %"control value 18.18", align 1
  %34 = load ptr, ptr %"control value 18.6", align 1
  store ptr %34, ptr %"control value 18.19", align 1
  %35 = load ptr, ptr %"control value 18.19", align 1
  %36 = getelementptr i8, ptr %35, i32 8
  store ptr %36, ptr %"control value 18.20", align 1
  %37 = load ptr, ptr %"control value 18.20", align 1
  %38 = load i64, ptr %37, align 1
  store i64 %38, ptr %"control value 18.21", align 1
  %39 = load ptr, ptr %"control value 18.18", align 1
  %40 = load i64, ptr %"control value 18.21", align 1
  store i64 %40, ptr %39, align 1
  %41 = load ptr, ptr %"control value 18.5", align 1
  store ptr %41, ptr %"control value 18.22", align 1
  %42 = load ptr, ptr %"control value 18.22", align 1
  %43 = getelementptr i8, ptr %42, i32 16
  store ptr %43, ptr %"control value 18.23", align 1
  %44 = load ptr, ptr %"control value 18.6", align 1
  store ptr %44, ptr %"control value 18.24", align 1
  %45 = load ptr, ptr %"control value 18.24", align 1
  %46 = getelementptr i8, ptr %45, i32 16
  store ptr %46, ptr %"control value 18.25", align 1
  %47 = load ptr, ptr %"control value 18.25", align 1
  %48 = load i64, ptr %47, align 1
  store i64 %48, ptr %"control value 18.26", align 1
  %49 = load ptr, ptr %"control value 18.23", align 1
  %50 = load i64, ptr %"control value 18.26", align 1
  store i64 %50, ptr %49, align 1
  store ptr %value, ptr %"control value 18.27", align 1
  %51 = load i64, ptr %raw, align 1
  store i64 %51, ptr %"control value 18.29", align 1
  store ptr %"control value 18.30", ptr %"control value 18.31", align 1
  store ptr %layout, ptr %"control value 18.32", align 1
  %52 = load ptr, ptr %"control value 18.31", align 1
  store ptr %52, ptr %"control value 18.33", align 1
  %53 = load ptr, ptr %"control value 18.33", align 1
  %54 = getelementptr i8, ptr %53, i32 0
  store ptr %54, ptr %"control value 18.34", align 1
  %55 = load ptr, ptr %"control value 18.32", align 1
  store ptr %55, ptr %"control value 18.35", align 1
  %56 = load ptr, ptr %"control value 18.35", align 1
  %57 = getelementptr i8, ptr %56, i32 0
  store ptr %57, ptr %"control value 18.36", align 1
  %58 = load ptr, ptr %"control value 18.36", align 1
  %59 = load i32, ptr %58, align 1
  store i32 %59, ptr %"control value 18.37", align 1
  %60 = load ptr, ptr %"control value 18.34", align 1
  %61 = load i32, ptr %"control value 18.37", align 1
  store i32 %61, ptr %60, align 1
  %62 = load ptr, ptr %"control value 18.31", align 1
  store ptr %62, ptr %"control value 18.38", align 1
  %63 = load ptr, ptr %"control value 18.38", align 1
  %64 = getelementptr i8, ptr %63, i32 4
  store ptr %64, ptr %"control value 18.39", align 1
  %65 = load ptr, ptr %"control value 18.32", align 1
  store ptr %65, ptr %"control value 18.40", align 1
  %66 = load ptr, ptr %"control value 18.40", align 1
  %67 = getelementptr i8, ptr %66, i32 4
  store ptr %67, ptr %"control value 18.41", align 1
  %68 = load ptr, ptr %"control value 18.41", align 1
  %69 = load i32, ptr %68, align 1
  store i32 %69, ptr %"control value 18.42", align 1
  %70 = load ptr, ptr %"control value 18.39", align 1
  %71 = load i32, ptr %"control value 18.42", align 1
  store i32 %71, ptr %70, align 1
  %72 = load ptr, ptr %"control value 18.31", align 1
  store ptr %72, ptr %"control value 18.43", align 1
  %73 = load ptr, ptr %"control value 18.43", align 1
  %74 = getelementptr i8, ptr %73, i32 8
  store ptr %74, ptr %"control value 18.44", align 1
  %75 = load ptr, ptr %"control value 18.32", align 1
  store ptr %75, ptr %"control value 18.45", align 1
  %76 = load ptr, ptr %"control value 18.45", align 1
  %77 = getelementptr i8, ptr %76, i32 8
  store ptr %77, ptr %"control value 18.46", align 1
  %78 = load ptr, ptr %"control value 18.46", align 1
  %79 = load i64, ptr %78, align 1
  store i64 %79, ptr %"control value 18.47", align 1
  %80 = load ptr, ptr %"control value 18.44", align 1
  %81 = load i64, ptr %"control value 18.47", align 1
  store i64 %81, ptr %80, align 1
  %82 = load ptr, ptr %"control value 18.31", align 1
  store ptr %82, ptr %"control value 18.48", align 1
  %83 = load ptr, ptr %"control value 18.48", align 1
  %84 = getelementptr i8, ptr %83, i32 16
  store ptr %84, ptr %"control value 18.49", align 1
  %85 = load ptr, ptr %"control value 18.32", align 1
  store ptr %85, ptr %"control value 18.50", align 1
  %86 = load ptr, ptr %"control value 18.50", align 1
  %87 = getelementptr i8, ptr %86, i32 16
  store ptr %87, ptr %"control value 18.51", align 1
  %88 = load ptr, ptr %"control value 18.51", align 1
  %89 = load i64, ptr %88, align 1
  store i64 %89, ptr %"control value 18.52", align 1
  %90 = load ptr, ptr %"control value 18.49", align 1
  %91 = load i64, ptr %"control value 18.52", align 1
  store i64 %91, ptr %90, align 1
  store ptr %"control value 18.30", ptr %"control value 18.53", align 1
  store ptr %"control value 18.28", ptr %"control value 18.54", align 1
  %92 = load i64, ptr %"control value 18.29", align 1
  %93 = load ptr, ptr %"control value 18.53", align 1
  %94 = load ptr, ptr %"control value 18.54", align 1
  call void @tower.fn.float_unpack(i64 %92, ptr %93, ptr %94)
  %95 = load ptr, ptr %"control value 18.27", align 1
  store ptr %95, ptr %"control value 18.55", align 1
  store ptr %"control value 18.28", ptr %"control value 18.56", align 1
  %96 = load ptr, ptr %"control value 18.55", align 1
  store ptr %96, ptr %"control value 18.57", align 1
  %97 = load ptr, ptr %"control value 18.57", align 1
  %98 = getelementptr i8, ptr %97, i32 0
  store ptr %98, ptr %"control value 18.58", align 1
  %99 = load ptr, ptr %"control value 18.56", align 1
  store ptr %99, ptr %"control value 18.59", align 1
  %100 = load ptr, ptr %"control value 18.59", align 1
  %101 = getelementptr i8, ptr %100, i32 0
  store ptr %101, ptr %"control value 18.60", align 1
  %102 = load ptr, ptr %"control value 18.60", align 1
  %103 = load i8, ptr %102, align 1
  store i8 %103, ptr %"control value 18.61", align 1
  %104 = load ptr, ptr %"control value 18.58", align 1
  %105 = load i8, ptr %"control value 18.61", align 1
  store i8 %105, ptr %104, align 1
  %106 = load ptr, ptr %"control value 18.55", align 1
  store ptr %106, ptr %"control value 18.62", align 1
  %107 = load ptr, ptr %"control value 18.62", align 1
  %108 = getelementptr i8, ptr %107, i32 4
  store ptr %108, ptr %"control value 18.63", align 1
  %109 = load ptr, ptr %"control value 18.56", align 1
  store ptr %109, ptr %"control value 18.64", align 1
  %110 = load ptr, ptr %"control value 18.64", align 1
  %111 = getelementptr i8, ptr %110, i32 4
  store ptr %111, ptr %"control value 18.65", align 1
  %112 = load ptr, ptr %"control value 18.65", align 1
  %113 = load i32, ptr %112, align 1
  store i32 %113, ptr %"control value 18.66", align 1
  %114 = load ptr, ptr %"control value 18.63", align 1
  %115 = load i32, ptr %"control value 18.66", align 1
  store i32 %115, ptr %114, align 1
  %116 = load ptr, ptr %"control value 18.55", align 1
  store ptr %116, ptr %"control value 18.67", align 1
  %117 = load ptr, ptr %"control value 18.67", align 1
  %118 = getelementptr i8, ptr %117, i32 8
  store ptr %118, ptr %"control value 18.68", align 1
  %119 = load ptr, ptr %"control value 18.56", align 1
  store ptr %119, ptr %"control value 18.69", align 1
  %120 = load ptr, ptr %"control value 18.69", align 1
  %121 = getelementptr i8, ptr %120, i32 8
  store ptr %121, ptr %"control value 18.70", align 1
  %122 = load ptr, ptr %"control value 18.70", align 1
  %123 = load i64, ptr %122, align 1
  store i64 %123, ptr %"control value 18.71", align 1
  %124 = load ptr, ptr %"control value 18.68", align 1
  %125 = load i64, ptr %"control value 18.71", align 1
  store i64 %125, ptr %124, align 1
  %126 = load ptr, ptr %"control value 18.55", align 1
  store ptr %126, ptr %"control value 18.72", align 1
  %127 = load ptr, ptr %"control value 18.72", align 1
  %128 = getelementptr i8, ptr %127, i32 16
  store ptr %128, ptr %"control value 18.73", align 1
  %129 = load ptr, ptr %"control value 18.56", align 1
  store ptr %129, ptr %"control value 18.74", align 1
  %130 = load ptr, ptr %"control value 18.74", align 1
  %131 = getelementptr i8, ptr %130, i32 16
  store ptr %131, ptr %"control value 18.75", align 1
  %132 = load ptr, ptr %"control value 18.75", align 1
  %133 = load i32, ptr %132, align 1
  store i32 %133, ptr %"control value 18.76", align 1
  %134 = load ptr, ptr %"control value 18.73", align 1
  %135 = load i32, ptr %"control value 18.76", align 1
  store i32 %135, ptr %134, align 1
  %136 = getelementptr i8, ptr %value, i32 4
  %137 = load i32, ptr %136, align 1
  store i32 %137, ptr %"control value 18.77", align 1
  %138 = load i32, ptr %"control value 18.77", align 1
  %139 = icmp eq i32 %138, 3
  %140 = zext i1 %139 to i8
  store i8 %140, ptr %"control value 18.78", align 1
  %141 = load i8, ptr %"control value 18.78", align 1
  store i8 %141, ptr %"control value 18.79", align 1
  %142 = load i8, ptr %"control value 18.78", align 1
  %143 = icmp ne i8 %142, 0
  br i1 %143, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %144 = getelementptr i8, ptr %value, i32 4
  %145 = load i32, ptr %144, align 1
  store i32 %145, ptr %"control value 18.80", align 1
  %146 = load i32, ptr %"control value 18.80", align 1
  %147 = icmp eq i32 %146, 2
  %148 = zext i1 %147 to i8
  store i8 %148, ptr %"control value 18.81", align 1
  %149 = load i8, ptr %"control value 18.81", align 1
  store i8 %149, ptr %"control value 18.79", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %150 = load i8, ptr %"control value 18.79", align 1
  %151 = icmp ne i8 %150, 0
  br i1 %151, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  ret i64 0

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  store i64 0, ptr %magnitude, align 1
  %152 = getelementptr i8, ptr %value, i32 4
  %153 = load i32, ptr %152, align 1
  store i32 %153, ptr %"control value 18.82", align 1
  %154 = load i32, ptr %"control value 18.82", align 1
  %155 = icmp ne i32 %154, 0
  %156 = zext i1 %155 to i8
  store i8 %156, ptr %"control value 18.83", align 1
  %157 = load i8, ptr %"control value 18.83", align 1
  store i8 %157, ptr %"control value 18.84", align 1
  %158 = load i8, ptr %"control value 18.83", align 1
  %159 = icmp ne i8 %158, 0
  br i1 %159, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %160 = getelementptr i8, ptr %value, i32 16
  %161 = load i32, ptr %160, align 1
  store i32 %161, ptr %"control value 18.85", align 1
  %162 = load i32, ptr %"control value 18.85", align 1
  %163 = icmp sge i32 %162, 0
  %164 = zext i1 %163 to i8
  store i8 %164, ptr %"control value 18.86", align 1
  %165 = load i8, ptr %"control value 18.86", align 1
  store i8 %165, ptr %"control value 18.84", align 1
  br label %if.end6

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5, %if.body4
  %166 = load i8, ptr %"control value 18.84", align 1
  %167 = icmp ne i8 %166, 0
  br i1 %167, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %168 = getelementptr i8, ptr %value, i32 16
  %169 = load i32, ptr %168, align 1
  store i32 %169, ptr %"control value 18.87", align 1
  store i32 64, ptr %"control value 18.88", align 1
  %170 = load i32, ptr %"control value 18.88", align 1
  %171 = zext i32 %170 to i64
  %172 = icmp ule i64 %171, 2147483647
  %173 = and i1 true, %172
  br i1 %173, label %valid, label %error

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.end17, %if.else8
  %174 = load i32, ptr %integer_width, align 1
  store i32 %174, ptr %"control value 18.118", align 1
  %175 = load i32, ptr %"control value 18.118", align 1
  %176 = call i64 @tower.fn.float_integer_mask(i32 %175)
  store i64 %176, ptr %"control value 18.119", align 1
  %177 = load i64, ptr %"control value 18.119", align 1
  store i64 %177, ptr %mask, align 1
  %178 = load i8, ptr %signed, align 1
  store i8 %178, ptr %"control value 18.120", align 1
  store i64 0, ptr %"control value 18.121", align 1
  %179 = load i8, ptr %"control value 18.120", align 1
  %180 = icmp ne i8 %179, 0
  br i1 %180, label %if.body28, label %if.else29

valid:                                            ; preds = %if.body7
  store i32 %170, ptr %"control value 18.89", align 1
  %181 = load i32, ptr %"control value 18.87", align 1
  %182 = load i32, ptr %"control value 18.89", align 1
  %183 = icmp sge i32 %181, %182
  %184 = zext i1 %183 to i8
  store i8 %184, ptr %"control value 18.90", align 1
  %185 = load i8, ptr %"control value 18.90", align 1
  %186 = icmp ne i8 %185, 0
  br i1 %186, label %if.body10, label %if.else11

error:                                            ; preds = %if.body7
  call void @tower_trap(ptr @39, i32 32749)
  unreachable

if.body10:                                        ; preds = %valid
  ret i64 0

if.else11:                                        ; preds = %valid
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %187 = getelementptr i8, ptr %value, i32 16
  %188 = load i32, ptr %187, align 1
  store i32 %188, ptr %"control value 18.91", align 1
  %189 = load i32, ptr %"control value 18.91", align 1
  %190 = sext i32 %189 to i64
  %191 = icmp sge i64 %190, 0
  %192 = icmp ule i64 %190, 4294967295
  %193 = and i1 %191, %192
  br i1 %193, label %valid13, label %error14

valid13:                                          ; preds = %if.end12
  store i32 %189, ptr %"control value 18.92", align 1
  %194 = load i32, ptr %"control value 18.92", align 1
  store i32 %194, ptr %exponent, align 1
  store ptr %magnitude, ptr %"control value 18.93", align 1
  %195 = load i32, ptr %exponent, align 1
  store i32 %195, ptr %"control value 18.94", align 1
  %196 = getelementptr i8, ptr %layout, i32 0
  %197 = load i32, ptr %196, align 1
  store i32 %197, ptr %"control value 18.95", align 1
  %198 = load i32, ptr %"control value 18.94", align 1
  %199 = load i32, ptr %"control value 18.95", align 1
  %200 = icmp ugt i32 %198, %199
  %201 = zext i1 %200 to i8
  store i8 %201, ptr %"control value 18.96", align 1
  store i64 0, ptr %"control value 18.97", align 1
  %202 = load i8, ptr %"control value 18.96", align 1
  %203 = icmp ne i8 %202, 0
  br i1 %203, label %if.body15, label %if.else16

error14:                                          ; preds = %if.end12
  call void @tower_trap(ptr @40, i32 32749)
  unreachable

if.body15:                                        ; preds = %valid13
  %204 = getelementptr i8, ptr %value, i32 8
  %205 = load i64, ptr %204, align 1
  store i64 %205, ptr %"control value 18.98", align 1
  %206 = load i32, ptr %exponent, align 1
  store i32 %206, ptr %"control value 18.99", align 1
  %207 = getelementptr i8, ptr %layout, i32 0
  %208 = load i32, ptr %207, align 1
  store i32 %208, ptr %"control value 18.100", align 1
  %209 = load i32, ptr %"control value 18.99", align 1
  %210 = load i32, ptr %"control value 18.100", align 1
  %211 = sub i32 %209, %210
  store i32 %211, ptr %"control value 18.101", align 1
  %212 = load i32, ptr %"control value 18.101", align 1
  %213 = and i32 %212, 63
  store i32 %213, ptr %"control value 18.102", align 1
  %214 = load i32, ptr %"control value 18.102", align 1
  store i32 %214, ptr %"control value 18.103", align 1
  %215 = load i64, ptr %"control value 18.98", align 1
  store i64 %215, ptr %"control value 18.104", align 1
  br label %loop

if.else16:                                        ; preds = %valid13
  %216 = getelementptr i8, ptr %value, i32 8
  %217 = load i64, ptr %216, align 1
  store i64 %217, ptr %"control value 18.108", align 1
  %218 = getelementptr i8, ptr %layout, i32 0
  %219 = load i32, ptr %218, align 1
  store i32 %219, ptr %"control value 18.109", align 1
  %220 = load i32, ptr %exponent, align 1
  store i32 %220, ptr %"control value 18.110", align 1
  %221 = load i32, ptr %"control value 18.109", align 1
  %222 = load i32, ptr %"control value 18.110", align 1
  %223 = sub i32 %221, %222
  store i32 %223, ptr %"control value 18.111", align 1
  %224 = load i32, ptr %"control value 18.111", align 1
  %225 = and i32 %224, 63
  store i32 %225, ptr %"control value 18.112", align 1
  %226 = load i32, ptr %"control value 18.112", align 1
  store i32 %226, ptr %"control value 18.113", align 1
  %227 = load i64, ptr %"control value 18.108", align 1
  store i64 %227, ptr %"control value 18.114", align 1
  br label %loop21

if.end17:                                         ; preds = %loop.end22, %loop.end
  %228 = load ptr, ptr %"control value 18.93", align 1
  %229 = load i64, ptr %"control value 18.97", align 1
  store i64 %229, ptr %228, align 1
  br label %if.end9

loop:                                             ; preds = %if.end20, %if.body15
  %230 = load i32, ptr %"control value 18.103", align 1
  %231 = icmp eq i32 %230, 0
  %232 = zext i1 %231 to i8
  store i8 %232, ptr %"control value 18.105", align 1
  %233 = load i8, ptr %"control value 18.105", align 1
  %234 = icmp ne i8 %233, 0
  br i1 %234, label %if.body18, label %if.else19

loop.end:                                         ; preds = %if.body18
  %235 = load i64, ptr %"control value 18.104", align 1
  store i64 %235, ptr %"control value 18.97", align 1
  br label %if.end17

if.body18:                                        ; preds = %loop
  br label %loop.end

if.else19:                                        ; preds = %loop
  br label %if.end20

if.end20:                                         ; preds = %if.else19
  %236 = load i64, ptr %"control value 18.104", align 1
  %237 = mul i64 %236, 2
  store i64 %237, ptr %"control value 18.106", align 1
  %238 = load i64, ptr %"control value 18.106", align 1
  store i64 %238, ptr %"control value 18.104", align 1
  %239 = load i32, ptr %"control value 18.103", align 1
  %240 = sub i32 %239, 1
  store i32 %240, ptr %"control value 18.107", align 1
  %241 = load i32, ptr %"control value 18.107", align 1
  store i32 %241, ptr %"control value 18.103", align 1
  br label %loop

loop21:                                           ; preds = %valid26, %if.else16
  %242 = load i32, ptr %"control value 18.113", align 1
  %243 = icmp eq i32 %242, 0
  %244 = zext i1 %243 to i8
  store i8 %244, ptr %"control value 18.115", align 1
  %245 = load i8, ptr %"control value 18.115", align 1
  %246 = icmp ne i8 %245, 0
  br i1 %246, label %if.body23, label %if.else24

loop.end22:                                       ; preds = %if.body23
  %247 = load i64, ptr %"control value 18.114", align 1
  store i64 %247, ptr %"control value 18.97", align 1
  br label %if.end17

if.body23:                                        ; preds = %loop21
  br label %loop.end22

if.else24:                                        ; preds = %loop21
  br label %if.end25

if.end25:                                         ; preds = %if.else24
  %248 = load i64, ptr %"control value 18.114", align 1
  br i1 true, label %valid26, label %error27

valid26:                                          ; preds = %if.end25
  %249 = udiv i64 %248, 2
  store i64 %249, ptr %"control value 18.116", align 1
  %250 = load i64, ptr %"control value 18.116", align 1
  store i64 %250, ptr %"control value 18.114", align 1
  %251 = load i32, ptr %"control value 18.113", align 1
  %252 = sub i32 %251, 1
  store i32 %252, ptr %"control value 18.117", align 1
  %253 = load i32, ptr %"control value 18.117", align 1
  store i32 %253, ptr %"control value 18.113", align 1
  br label %loop21

error27:                                          ; preds = %if.end25
  call void @tower_trap(ptr @41, i32 32749)
  unreachable

if.body28:                                        ; preds = %if.end9
  %254 = load i64, ptr %mask, align 1
  store i64 %254, ptr %"control value 18.122", align 1
  store i32 1, ptr %"control value 18.123", align 1
  %255 = load i32, ptr %"control value 18.123", align 1
  store i32 %255, ptr %"control value 18.124", align 1
  %256 = load i64, ptr %"control value 18.122", align 1
  store i64 %256, ptr %"control value 18.125", align 1
  br label %loop31

if.else29:                                        ; preds = %if.end9
  %257 = load i64, ptr %mask, align 1
  store i64 %257, ptr %"control value 18.132", align 1
  %258 = load i64, ptr %"control value 18.132", align 1
  store i64 %258, ptr %"control value 18.121", align 1
  br label %if.end30

if.end30:                                         ; preds = %valid38, %if.else29
  %259 = load i64, ptr %"control value 18.121", align 1
  store i64 %259, ptr %limit, align 1
  %260 = load i64, ptr %magnitude, align 1
  store i64 %260, ptr %"control value 18.133", align 1
  %261 = load i64, ptr %limit, align 1
  store i64 %261, ptr %"control value 18.134", align 1
  %262 = load i64, ptr %"control value 18.133", align 1
  %263 = load i64, ptr %"control value 18.134", align 1
  %264 = icmp ugt i64 %262, %263
  %265 = zext i1 %264 to i8
  store i8 %265, ptr %"control value 18.135", align 1
  %266 = load i8, ptr %"control value 18.135", align 1
  store i8 %266, ptr %"control value 18.136", align 1
  %267 = load i8, ptr %"control value 18.135", align 1
  %268 = icmp ne i8 %267, 0
  br i1 %268, label %if.body40, label %if.else41

loop31:                                           ; preds = %valid36, %if.body28
  %269 = load i32, ptr %"control value 18.124", align 1
  %270 = icmp eq i32 %269, 0
  %271 = zext i1 %270 to i8
  store i8 %271, ptr %"control value 18.126", align 1
  %272 = load i8, ptr %"control value 18.126", align 1
  %273 = icmp ne i8 %272, 0
  br i1 %273, label %if.body33, label %if.else34

loop.end32:                                       ; preds = %if.body33
  %274 = getelementptr i8, ptr %value, i32 0
  %275 = load i8, ptr %274, align 1
  store i8 %275, ptr %"control value 18.129", align 1
  %276 = load i8, ptr %"control value 18.129", align 1
  %277 = zext i8 %276 to i64
  %278 = icmp ule i64 %277, -1
  %279 = and i1 true, %278
  br i1 %279, label %valid38, label %error39

if.body33:                                        ; preds = %loop31
  br label %loop.end32

if.else34:                                        ; preds = %loop31
  br label %if.end35

if.end35:                                         ; preds = %if.else34
  %280 = load i64, ptr %"control value 18.125", align 1
  br i1 true, label %valid36, label %error37

valid36:                                          ; preds = %if.end35
  %281 = udiv i64 %280, 2
  store i64 %281, ptr %"control value 18.127", align 1
  %282 = load i64, ptr %"control value 18.127", align 1
  store i64 %282, ptr %"control value 18.125", align 1
  %283 = load i32, ptr %"control value 18.124", align 1
  %284 = sub i32 %283, 1
  store i32 %284, ptr %"control value 18.128", align 1
  %285 = load i32, ptr %"control value 18.128", align 1
  store i32 %285, ptr %"control value 18.124", align 1
  br label %loop31

error37:                                          ; preds = %if.end35
  call void @tower_trap(ptr @42, i32 32462)
  unreachable

valid38:                                          ; preds = %loop.end32
  %286 = zext i8 %276 to i64
  store i64 %286, ptr %"control value 18.130", align 1
  %287 = load i64, ptr %"control value 18.125", align 1
  %288 = load i64, ptr %"control value 18.130", align 1
  %289 = add i64 %287, %288
  store i64 %289, ptr %"control value 18.131", align 1
  %290 = load i64, ptr %"control value 18.131", align 1
  store i64 %290, ptr %"control value 18.121", align 1
  br label %if.end30

error39:                                          ; preds = %loop.end32
  call void @tower_trap(ptr @43, i32 32462)
  unreachable

if.body40:                                        ; preds = %if.end30
  br label %if.end42

if.else41:                                        ; preds = %if.end30
  %291 = load i8, ptr %signed, align 1
  store i8 %291, ptr %"control value 18.137", align 1
  %292 = load i8, ptr %"control value 18.137", align 1
  %293 = icmp eq i8 0, %292
  %294 = zext i1 %293 to i8
  store i8 %294, ptr %"control value 18.138", align 1
  %295 = load i8, ptr %"control value 18.138", align 1
  store i8 %295, ptr %"control value 18.139", align 1
  %296 = load i8, ptr %"control value 18.138", align 1
  %297 = icmp ne i8 %296, 0
  br i1 %297, label %if.body43, label %if.else44

if.end42:                                         ; preds = %if.end48, %if.body40
  %298 = load i8, ptr %"control value 18.136", align 1
  %299 = icmp ne i8 %298, 0
  br i1 %299, label %if.body49, label %if.else50

if.body43:                                        ; preds = %if.else41
  %300 = getelementptr i8, ptr %value, i32 0
  %301 = load i8, ptr %300, align 1
  store i8 %301, ptr %"control value 18.140", align 1
  %302 = load i8, ptr %"control value 18.140", align 1
  store i8 %302, ptr %"control value 18.139", align 1
  br label %if.end45

if.else44:                                        ; preds = %if.else41
  br label %if.end45

if.end45:                                         ; preds = %if.else44, %if.body43
  %303 = load i8, ptr %"control value 18.139", align 1
  store i8 %303, ptr %"control value 18.141", align 1
  %304 = load i8, ptr %"control value 18.139", align 1
  %305 = icmp ne i8 %304, 0
  br i1 %305, label %if.body46, label %if.else47

if.body46:                                        ; preds = %if.end45
  %306 = load i64, ptr %magnitude, align 1
  store i64 %306, ptr %"control value 18.142", align 1
  %307 = load i64, ptr %"control value 18.142", align 1
  %308 = icmp ne i64 %307, 0
  %309 = zext i1 %308 to i8
  store i8 %309, ptr %"control value 18.143", align 1
  %310 = load i8, ptr %"control value 18.143", align 1
  store i8 %310, ptr %"control value 18.141", align 1
  br label %if.end48

if.else47:                                        ; preds = %if.end45
  br label %if.end48

if.end48:                                         ; preds = %if.else47, %if.body46
  %311 = load i8, ptr %"control value 18.141", align 1
  store i8 %311, ptr %"control value 18.136", align 1
  br label %if.end42

if.body49:                                        ; preds = %if.end42
  ret i64 0

if.else50:                                        ; preds = %if.end42
  br label %if.end51

if.end51:                                         ; preds = %if.else50
  %312 = load ptr, ptr %ok, align 1
  store ptr %312, ptr %"control value 18.144", align 1
  %313 = load ptr, ptr %"control value 18.144", align 1
  store i8 1, ptr %313, align 1
  %314 = getelementptr i8, ptr %value, i32 0
  %315 = load i8, ptr %314, align 1
  store i8 %315, ptr %"control value 18.145", align 1
  store i64 0, ptr %"control value 18.146", align 1
  %316 = load i8, ptr %"control value 18.145", align 1
  %317 = icmp ne i8 %316, 0
  br i1 %317, label %if.body52, label %if.else53

if.body52:                                        ; preds = %if.end51
  br i1 true, label %valid55, label %error56

if.else53:                                        ; preds = %if.end51
  %318 = load i64, ptr %magnitude, align 1
  store i64 %318, ptr %"control value 18.150", align 1
  %319 = load i64, ptr %"control value 18.150", align 1
  store i64 %319, ptr %"control value 18.146", align 1
  br label %if.end54

if.end54:                                         ; preds = %valid55, %if.else53
  %320 = load i64, ptr %mask, align 1
  store i64 %320, ptr %"control value 18.151", align 1
  %321 = load i64, ptr %"control value 18.146", align 1
  %322 = load i64, ptr %"control value 18.151", align 1
  %323 = and i64 %321, %322
  store i64 %323, ptr %"control value 18.152", align 1
  %324 = load i64, ptr %"control value 18.152", align 1
  ret i64 %324

valid55:                                          ; preds = %if.body52
  store i64 0, ptr %"control value 18.147", align 1
  %325 = load i64, ptr %magnitude, align 1
  store i64 %325, ptr %"control value 18.148", align 1
  %326 = load i64, ptr %"control value 18.147", align 1
  %327 = load i64, ptr %"control value 18.148", align 1
  %328 = sub i64 %326, %327
  store i64 %328, ptr %"control value 18.149", align 1
  %329 = load i64, ptr %"control value 18.149", align 1
  store i64 %329, ptr %"control value 18.146", align 1
  br label %if.end54

error56:                                          ; preds = %if.body52
  call void @tower_trap(ptr @44, i32 32462)
  unreachable
}

define internal void @tower.fn.float_big_set(ptr %0, i64 %1) {
entry:
  %value = alloca ptr, align 4
  %number = alloca i64, align 8
  %"control value 19.0" = alloca ptr, align 4
  %"control value 19.1" = alloca ptr, align 4
  %"control value 19.2" = alloca i64, align 8
  %"control value 19.3" = alloca i8, align 1
  %"control value 19.4" = alloca i32, align 4
  %"control value 19.5" = alloca ptr, align 4
  %"control value 19.6" = alloca ptr, align 4
  %"control value 19.7" = alloca i64, align 8
  %"control value 19.8" = alloca i64, align 8
  %"control value 19.9" = alloca i64, align 8
  %"control value 19.10" = alloca i32, align 4
  %"control value 19.11" = alloca i64, align 8
  %"control value 19.12" = alloca i64, align 8
  %"control value 19.13" = alloca i8, align 1
  %"control value 19.14" = alloca ptr, align 4
  %"control value 19.15" = alloca ptr, align 4
  %"control value 19.16" = alloca i64, align 8
  %"control value 19.17" = alloca i32, align 4
  %"control value 19.18" = alloca i32, align 4
  %"control value 19.19" = alloca i32, align 4
  %"control value 19.20" = alloca i64, align 8
  %"control value 19.21" = alloca i8, align 1
  %"control value 19.22" = alloca i64, align 8
  %"control value 19.23" = alloca i32, align 4
  %"control value 19.24" = alloca i32, align 4
  %"control value 19.25" = alloca ptr, align 4
  %"control value 19.26" = alloca ptr, align 4
  store ptr %0, ptr %value, align 1
  store i64 %1, ptr %number, align 1
  %2 = load ptr, ptr %value, align 1
  store ptr %2, ptr %"control value 19.0", align 1
  %3 = load ptr, ptr %"control value 19.0", align 1
  %4 = getelementptr i8, ptr %3, i32 2048
  store ptr %4, ptr %"control value 19.1", align 1
  %5 = load i64, ptr %number, align 1
  store i64 %5, ptr %"control value 19.2", align 1
  %6 = load i64, ptr %"control value 19.2", align 1
  %7 = icmp eq i64 %6, 0
  %8 = zext i1 %7 to i8
  store i8 %8, ptr %"control value 19.3", align 1
  store i32 0, ptr %"control value 19.4", align 1
  %9 = load i8, ptr %"control value 19.3", align 1
  %10 = icmp ne i8 %9, 0
  br i1 %10, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  store i32 0, ptr %"control value 19.4", align 1
  br label %if.end

if.else:                                          ; preds = %entry
  store i32 1, ptr %"control value 19.4", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %11 = load ptr, ptr %"control value 19.1", align 1
  %12 = load i32, ptr %"control value 19.4", align 1
  store i32 %12, ptr %11, align 1
  %13 = load ptr, ptr %value, align 1
  store ptr %13, ptr %"control value 19.5", align 1
  %14 = load ptr, ptr %"control value 19.5", align 1
  %15 = getelementptr i8, ptr %14, i32 0
  %16 = getelementptr i8, ptr %15, i32 0
  store ptr %16, ptr %"control value 19.6", align 1
  %17 = load i64, ptr %number, align 1
  store i64 %17, ptr %"control value 19.7", align 1
  store i64 4294967295, ptr %"control value 19.8", align 1
  %18 = load i64, ptr %"control value 19.7", align 1
  %19 = load i64, ptr %"control value 19.8", align 1
  %20 = and i64 %18, %19
  store i64 %20, ptr %"control value 19.9", align 1
  %21 = load i64, ptr %"control value 19.9", align 1
  %22 = icmp ule i64 %21, 4294967295
  %23 = and i1 true, %22
  br i1 %23, label %valid, label %error

valid:                                            ; preds = %if.end
  %24 = trunc i64 %21 to i32
  store i32 %24, ptr %"control value 19.10", align 1
  %25 = load ptr, ptr %"control value 19.6", align 1
  %26 = load i32, ptr %"control value 19.10", align 1
  store i32 %26, ptr %25, align 1
  %27 = load i64, ptr %number, align 1
  store i64 %27, ptr %"control value 19.11", align 1
  store i64 4294967295, ptr %"control value 19.12", align 1
  %28 = load i64, ptr %"control value 19.11", align 1
  %29 = load i64, ptr %"control value 19.12", align 1
  %30 = icmp ugt i64 %28, %29
  %31 = zext i1 %30 to i8
  store i8 %31, ptr %"control value 19.13", align 1
  %32 = load i8, ptr %"control value 19.13", align 1
  %33 = icmp ne i8 %32, 0
  br i1 %33, label %if.body1, label %if.else2

error:                                            ; preds = %if.end
  call void @tower_trap(ptr @45, i32 34583)
  unreachable

if.body1:                                         ; preds = %valid
  %34 = load ptr, ptr %value, align 1
  store ptr %34, ptr %"control value 19.14", align 1
  %35 = load ptr, ptr %"control value 19.14", align 1
  %36 = getelementptr i8, ptr %35, i32 0
  %37 = getelementptr i8, ptr %36, i32 4
  store ptr %37, ptr %"control value 19.15", align 1
  %38 = load i64, ptr %number, align 1
  store i64 %38, ptr %"control value 19.16", align 1
  store i32 32, ptr %"control value 19.17", align 1
  %39 = load i32, ptr %"control value 19.17", align 1
  %40 = and i32 %39, 63
  store i32 %40, ptr %"control value 19.18", align 1
  %41 = load i32, ptr %"control value 19.18", align 1
  store i32 %41, ptr %"control value 19.19", align 1
  %42 = load i64, ptr %"control value 19.16", align 1
  store i64 %42, ptr %"control value 19.20", align 1
  br label %loop

if.else2:                                         ; preds = %valid
  br label %if.end3

if.end3:                                          ; preds = %valid9, %if.else2
  ret void

loop:                                             ; preds = %valid7, %if.body1
  %43 = load i32, ptr %"control value 19.19", align 1
  %44 = icmp eq i32 %43, 0
  %45 = zext i1 %44 to i8
  store i8 %45, ptr %"control value 19.21", align 1
  %46 = load i8, ptr %"control value 19.21", align 1
  %47 = icmp ne i8 %46, 0
  br i1 %47, label %if.body4, label %if.else5

loop.end:                                         ; preds = %if.body4
  %48 = load i64, ptr %"control value 19.20", align 1
  %49 = icmp ule i64 %48, 4294967295
  %50 = and i1 true, %49
  br i1 %50, label %valid9, label %error10

if.body4:                                         ; preds = %loop
  br label %loop.end

if.else5:                                         ; preds = %loop
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %51 = load i64, ptr %"control value 19.20", align 1
  br i1 true, label %valid7, label %error8

valid7:                                           ; preds = %if.end6
  %52 = udiv i64 %51, 2
  store i64 %52, ptr %"control value 19.22", align 1
  %53 = load i64, ptr %"control value 19.22", align 1
  store i64 %53, ptr %"control value 19.20", align 1
  %54 = load i32, ptr %"control value 19.19", align 1
  %55 = sub i32 %54, 1
  store i32 %55, ptr %"control value 19.23", align 1
  %56 = load i32, ptr %"control value 19.23", align 1
  store i32 %56, ptr %"control value 19.19", align 1
  br label %loop

error8:                                           ; preds = %if.end6
  call void @tower_trap(ptr @46, i32 34714)
  unreachable

valid9:                                           ; preds = %loop.end
  %57 = trunc i64 %48 to i32
  store i32 %57, ptr %"control value 19.24", align 1
  %58 = load ptr, ptr %"control value 19.15", align 1
  %59 = load i32, ptr %"control value 19.24", align 1
  store i32 %59, ptr %58, align 1
  %60 = load ptr, ptr %value, align 1
  store ptr %60, ptr %"control value 19.25", align 1
  %61 = load ptr, ptr %"control value 19.25", align 1
  %62 = getelementptr i8, ptr %61, i32 2048
  store ptr %62, ptr %"control value 19.26", align 1
  %63 = load ptr, ptr %"control value 19.26", align 1
  store i32 2, ptr %63, align 1
  br label %if.end3

error10:                                          ; preds = %loop.end
  call void @tower_trap(ptr @47, i32 34714)
  unreachable
}

define internal void @tower.fn.float_big_multiply(ptr %0, i32 %1, i32 %2) {
entry:
  %value = alloca ptr, align 4
  %factor = alloca i32, align 4
  %extra = alloca i32, align 4
  %carry = alloca i64, align 8
  %i = alloca i32, align 4
  %product = alloca i64, align 8
  %"control check 20.0" = alloca i8, align 1
  %"control value 20.0" = alloca i32, align 4
  %"control value 20.1" = alloca i64, align 8
  %"control value 20.2" = alloca i32, align 4
  %"control value 20.3" = alloca ptr, align 4
  %"control value 20.4" = alloca i32, align 4
  %"control value 20.5" = alloca i8, align 1
  %"control value 20.6" = alloca i8, align 1
  %"control value 20.7" = alloca ptr, align 4
  %"control value 20.8" = alloca i32, align 4
  %"control value 20.9" = alloca i32, align 4
  %"control value 20.10" = alloca i64, align 8
  %"control value 20.11" = alloca i32, align 4
  %"control value 20.12" = alloca i64, align 8
  %"control value 20.13" = alloca i64, align 8
  %"control value 20.14" = alloca i64, align 8
  %"control value 20.15" = alloca i64, align 8
  %"control value 20.16" = alloca ptr, align 4
  %"control value 20.17" = alloca i32, align 4
  %"control value 20.18" = alloca ptr, align 4
  %"control value 20.19" = alloca i64, align 8
  %"control value 20.20" = alloca i64, align 8
  %"control value 20.21" = alloca i64, align 8
  %"control value 20.22" = alloca i32, align 4
  %"control value 20.23" = alloca ptr, align 4
  %"control value 20.24" = alloca i64, align 8
  %"control value 20.25" = alloca i32, align 4
  %"control value 20.26" = alloca i32, align 4
  %"control value 20.27" = alloca i32, align 4
  %"control value 20.28" = alloca i64, align 8
  %"control value 20.29" = alloca i8, align 1
  %"control value 20.30" = alloca i64, align 8
  %"control value 20.31" = alloca i32, align 4
  %"control value 20.32" = alloca ptr, align 4
  %"control value 20.33" = alloca i32, align 4
  %"control value 20.34" = alloca i32, align 4
  %"control value 20.35" = alloca i64, align 8
  %"control value 20.36" = alloca i8, align 1
  %"control value 20.37" = alloca ptr, align 4
  %"control value 20.38" = alloca i32, align 4
  %"control value 20.39" = alloca i32, align 4
  %"control value 20.40" = alloca i8, align 1
  %"control value 20.41" = alloca ptr, align 4
  %"control value 20.42" = alloca ptr, align 4
  %"control value 20.43" = alloca ptr, align 4
  %"control value 20.44" = alloca i32, align 4
  %"control value 20.45" = alloca i32, align 4
  %"control value 20.46" = alloca ptr, align 4
  %"control value 20.47" = alloca i64, align 8
  %"control value 20.48" = alloca i32, align 4
  store ptr %0, ptr %value, align 1
  store i32 %1, ptr %factor, align 1
  store i32 %2, ptr %extra, align 1
  %3 = load i32, ptr %extra, align 1
  store i32 %3, ptr %"control value 20.0", align 1
  %4 = load i32, ptr %"control value 20.0", align 1
  %5 = zext i32 %4 to i64
  store i64 %5, ptr %"control value 20.1", align 1
  %6 = load i64, ptr %"control value 20.1", align 1
  store i64 %6, ptr %carry, align 1
  store i32 0, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end, %entry
  %7 = load i32, ptr %i, align 1
  store i32 %7, ptr %"control value 20.2", align 1
  %8 = load ptr, ptr %value, align 1
  store ptr %8, ptr %"control value 20.3", align 1
  %9 = load ptr, ptr %"control value 20.3", align 1
  %10 = getelementptr i8, ptr %9, i32 2048
  %11 = load i32, ptr %10, align 1
  store i32 %11, ptr %"control value 20.4", align 1
  %12 = load i32, ptr %"control value 20.2", align 1
  %13 = load i32, ptr %"control value 20.4", align 1
  %14 = icmp ult i32 %12, %13
  %15 = zext i1 %14 to i8
  store i8 %15, ptr %"control value 20.5", align 1
  %16 = load i8, ptr %"control value 20.5", align 1
  store i8 %16, ptr %"control check 20.0", align 1
  %17 = load i8, ptr %"control check 20.0", align 1
  store i8 %17, ptr %"control value 20.6", align 1
  %18 = load i8, ptr %"control value 20.6", align 1
  %19 = icmp ne i8 %18, 0
  br i1 %19, label %if.body, label %if.else

loop.end:                                         ; preds = %if.else
  %20 = load i64, ptr %carry, align 1
  store i64 %20, ptr %"control value 20.35", align 1
  %21 = load i64, ptr %"control value 20.35", align 1
  %22 = icmp ne i64 %21, 0
  %23 = zext i1 %22 to i8
  store i8 %23, ptr %"control value 20.36", align 1
  %24 = load i8, ptr %"control value 20.36", align 1
  %25 = icmp ne i8 %24, 0
  br i1 %25, label %if.body8, label %if.else9

if.body:                                          ; preds = %loop
  %26 = load ptr, ptr %value, align 1
  store ptr %26, ptr %"control value 20.7", align 1
  %27 = load i32, ptr %i, align 1
  store i32 %27, ptr %"control value 20.8", align 1
  %28 = load ptr, ptr %"control value 20.7", align 1
  %29 = getelementptr i8, ptr %28, i32 0
  %30 = load i32, ptr %"control value 20.8", align 1
  %31 = mul i32 %30, 4
  %32 = getelementptr i8, ptr %29, i32 %31
  %33 = load i32, ptr %32, align 1
  store i32 %33, ptr %"control value 20.9", align 1
  %34 = load i32, ptr %"control value 20.9", align 1
  %35 = zext i32 %34 to i64
  store i64 %35, ptr %"control value 20.10", align 1
  %36 = load i32, ptr %factor, align 1
  store i32 %36, ptr %"control value 20.11", align 1
  %37 = load i32, ptr %"control value 20.11", align 1
  %38 = zext i32 %37 to i64
  store i64 %38, ptr %"control value 20.12", align 1
  %39 = load i64, ptr %"control value 20.10", align 1
  %40 = load i64, ptr %"control value 20.12", align 1
  %41 = mul i64 %39, %40
  store i64 %41, ptr %"control value 20.13", align 1
  %42 = load i64, ptr %carry, align 1
  store i64 %42, ptr %"control value 20.14", align 1
  %43 = load i64, ptr %"control value 20.13", align 1
  %44 = load i64, ptr %"control value 20.14", align 1
  %45 = add i64 %43, %44
  store i64 %45, ptr %"control value 20.15", align 1
  %46 = load i64, ptr %"control value 20.15", align 1
  store i64 %46, ptr %product, align 1
  %47 = load ptr, ptr %value, align 1
  store ptr %47, ptr %"control value 20.16", align 1
  %48 = load i32, ptr %i, align 1
  store i32 %48, ptr %"control value 20.17", align 1
  %49 = load ptr, ptr %"control value 20.16", align 1
  %50 = getelementptr i8, ptr %49, i32 0
  %51 = load i32, ptr %"control value 20.17", align 1
  %52 = mul i32 %51, 4
  %53 = getelementptr i8, ptr %50, i32 %52
  store ptr %53, ptr %"control value 20.18", align 1
  %54 = load i64, ptr %product, align 1
  store i64 %54, ptr %"control value 20.19", align 1
  store i64 4294967295, ptr %"control value 20.20", align 1
  %55 = load i64, ptr %"control value 20.19", align 1
  %56 = load i64, ptr %"control value 20.20", align 1
  %57 = and i64 %55, %56
  store i64 %57, ptr %"control value 20.21", align 1
  %58 = load i64, ptr %"control value 20.21", align 1
  %59 = icmp ule i64 %58, 4294967295
  %60 = and i1 true, %59
  br i1 %60, label %valid, label %error

if.else:                                          ; preds = %loop
  br label %loop.end

if.end:                                           ; preds = %loop.end2
  store ptr %i, ptr %"control value 20.32", align 1
  %61 = load ptr, ptr %"control value 20.32", align 1
  %62 = load i32, ptr %61, align 1
  store i32 %62, ptr %"control value 20.33", align 1
  %63 = load i32, ptr %"control value 20.33", align 1
  %64 = add i32 %63, 1
  store i32 %64, ptr %"control value 20.34", align 1
  %65 = load ptr, ptr %"control value 20.32", align 1
  %66 = load i32, ptr %"control value 20.34", align 1
  store i32 %66, ptr %65, align 1
  br label %loop

valid:                                            ; preds = %if.body
  %67 = trunc i64 %58 to i32
  store i32 %67, ptr %"control value 20.22", align 1
  %68 = load ptr, ptr %"control value 20.18", align 1
  %69 = load i32, ptr %"control value 20.22", align 1
  store i32 %69, ptr %68, align 1
  store ptr %carry, ptr %"control value 20.23", align 1
  %70 = load i64, ptr %product, align 1
  store i64 %70, ptr %"control value 20.24", align 1
  store i32 32, ptr %"control value 20.25", align 1
  %71 = load i32, ptr %"control value 20.25", align 1
  %72 = and i32 %71, 63
  store i32 %72, ptr %"control value 20.26", align 1
  %73 = load i32, ptr %"control value 20.26", align 1
  store i32 %73, ptr %"control value 20.27", align 1
  %74 = load i64, ptr %"control value 20.24", align 1
  store i64 %74, ptr %"control value 20.28", align 1
  br label %loop1

error:                                            ; preds = %if.body
  call void @tower_trap(ptr @48, i32 34955)
  unreachable

loop1:                                            ; preds = %valid6, %valid
  %75 = load i32, ptr %"control value 20.27", align 1
  %76 = icmp eq i32 %75, 0
  %77 = zext i1 %76 to i8
  store i8 %77, ptr %"control value 20.29", align 1
  %78 = load i8, ptr %"control value 20.29", align 1
  %79 = icmp ne i8 %78, 0
  br i1 %79, label %if.body3, label %if.else4

loop.end2:                                        ; preds = %if.body3
  %80 = load ptr, ptr %"control value 20.23", align 1
  %81 = load i64, ptr %"control value 20.28", align 1
  store i64 %81, ptr %80, align 1
  br label %if.end

if.body3:                                         ; preds = %loop1
  br label %loop.end2

if.else4:                                         ; preds = %loop1
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  %82 = load i64, ptr %"control value 20.28", align 1
  br i1 true, label %valid6, label %error7

valid6:                                           ; preds = %if.end5
  %83 = udiv i64 %82, 2
  store i64 %83, ptr %"control value 20.30", align 1
  %84 = load i64, ptr %"control value 20.30", align 1
  store i64 %84, ptr %"control value 20.28", align 1
  %85 = load i32, ptr %"control value 20.27", align 1
  %86 = sub i32 %85, 1
  store i32 %86, ptr %"control value 20.31", align 1
  %87 = load i32, ptr %"control value 20.31", align 1
  store i32 %87, ptr %"control value 20.27", align 1
  br label %loop1

error7:                                           ; preds = %if.end5
  call void @tower_trap(ptr @49, i32 34955)
  unreachable

if.body8:                                         ; preds = %loop.end
  %88 = load ptr, ptr %value, align 1
  store ptr %88, ptr %"control value 20.37", align 1
  %89 = load ptr, ptr %"control value 20.37", align 1
  %90 = getelementptr i8, ptr %89, i32 2048
  %91 = load i32, ptr %90, align 1
  store i32 %91, ptr %"control value 20.38", align 1
  store i32 512, ptr %"control value 20.39", align 1
  %92 = load i32, ptr %"control value 20.38", align 1
  %93 = load i32, ptr %"control value 20.39", align 1
  %94 = icmp eq i32 %92, %93
  %95 = zext i1 %94 to i8
  store i8 %95, ptr %"control value 20.40", align 1
  %96 = load i8, ptr %"control value 20.40", align 1
  %97 = icmp ne i8 %96, 0
  br i1 %97, label %if.body11, label %if.else12

if.else9:                                         ; preds = %loop.end
  br label %if.end10

if.end10:                                         ; preds = %valid14, %if.else9
  ret void

if.body11:                                        ; preds = %if.body8
  call void @tower_trap(ptr @tower.string.2, i32 0)
  unreachable

if.else12:                                        ; preds = %if.body8
  br label %if.end13

if.end13:                                         ; preds = %if.else12
  %98 = load ptr, ptr %value, align 1
  store ptr %98, ptr %"control value 20.41", align 1
  %99 = load ptr, ptr %value, align 1
  store ptr %99, ptr %"control value 20.42", align 1
  %100 = load ptr, ptr %"control value 20.42", align 1
  %101 = getelementptr i8, ptr %100, i32 2048
  store ptr %101, ptr %"control value 20.43", align 1
  %102 = load ptr, ptr %"control value 20.43", align 1
  %103 = load i32, ptr %102, align 1
  store i32 %103, ptr %"control value 20.44", align 1
  %104 = load i32, ptr %"control value 20.44", align 1
  %105 = add i32 %104, 1
  store i32 %105, ptr %"control value 20.45", align 1
  %106 = load ptr, ptr %"control value 20.43", align 1
  %107 = load i32, ptr %"control value 20.45", align 1
  store i32 %107, ptr %106, align 1
  %108 = load ptr, ptr %"control value 20.41", align 1
  %109 = getelementptr i8, ptr %108, i32 0
  %110 = load i32, ptr %"control value 20.44", align 1
  %111 = mul i32 %110, 4
  %112 = getelementptr i8, ptr %109, i32 %111
  store ptr %112, ptr %"control value 20.46", align 1
  %113 = load i64, ptr %carry, align 1
  store i64 %113, ptr %"control value 20.47", align 1
  %114 = load i64, ptr %"control value 20.47", align 1
  %115 = icmp ule i64 %114, 4294967295
  %116 = and i1 true, %115
  br i1 %116, label %valid14, label %error15

valid14:                                          ; preds = %if.end13
  %117 = trunc i64 %114 to i32
  store i32 %117, ptr %"control value 20.48", align 1
  %118 = load ptr, ptr %"control value 20.46", align 1
  %119 = load i32, ptr %"control value 20.48", align 1
  store i32 %119, ptr %118, align 1
  br label %if.end10

error15:                                          ; preds = %if.end13
  call void @tower_trap(ptr @50, i32 35170)
  unreachable
}

define internal void @tower.fn.float_big_shift(ptr %0, i32 %1) {
entry:
  %value = alloca ptr, align 4
  %count = alloca i32, align 4
  %words = alloca i32, align 4
  %bits_count = alloca i32, align 4
  %carry = alloca i32, align 4
  %i = alloca i32, align 4
  %combined = alloca i64, align 8
  %"control check 22.0" = alloca i8, align 1
  %index = alloca i32, align 4
  %"control check 22.1" = alloca i8, align 1
  %i1 = alloca i32, align 4
  %"control check 22.2" = alloca i8, align 1
  %"control value 22.0" = alloca ptr, align 4
  %"control value 22.1" = alloca i32, align 4
  %"control value 22.2" = alloca i8, align 1
  %"control value 22.3" = alloca i8, align 1
  %"control value 22.4" = alloca i32, align 4
  %"control value 22.5" = alloca i8, align 1
  %"control value 22.6" = alloca i32, align 4
  %"control value 22.7" = alloca i32, align 4
  %"control value 22.8" = alloca i32, align 4
  %"control value 22.9" = alloca i32, align 4
  %"control value 22.10" = alloca i32, align 4
  %"control value 22.11" = alloca i32, align 4
  %"control value 22.12" = alloca i32, align 4
  %"control value 22.13" = alloca ptr, align 4
  %"control value 22.14" = alloca i32, align 4
  %"control value 22.15" = alloca i32, align 4
  %"control value 22.16" = alloca i32, align 4
  %"control value 22.17" = alloca i32, align 4
  %"control value 22.18" = alloca i32, align 4
  %"control value 22.19" = alloca i8, align 1
  %"control value 22.20" = alloca i32, align 4
  %"control value 22.21" = alloca ptr, align 4
  %"control value 22.22" = alloca i32, align 4
  %"control value 22.23" = alloca i8, align 1
  %"control value 22.24" = alloca i8, align 1
  %"control value 22.25" = alloca ptr, align 4
  %"control value 22.26" = alloca i32, align 4
  %"control value 22.27" = alloca i32, align 4
  %"control value 22.28" = alloca i64, align 8
  %"control value 22.29" = alloca i32, align 4
  %"control value 22.30" = alloca i32, align 4
  %"control value 22.31" = alloca i32, align 4
  %"control value 22.32" = alloca i64, align 8
  %"control value 22.33" = alloca i8, align 1
  %"control value 22.34" = alloca i64, align 8
  %"control value 22.35" = alloca i32, align 4
  %"control value 22.36" = alloca i32, align 4
  %"control value 22.37" = alloca i64, align 8
  %"control value 22.38" = alloca i64, align 8
  %"control value 22.39" = alloca ptr, align 4
  %"control value 22.40" = alloca i32, align 4
  %"control value 22.41" = alloca ptr, align 4
  %"control value 22.42" = alloca i64, align 8
  %"control value 22.43" = alloca i64, align 8
  %"control value 22.44" = alloca i64, align 8
  %"control value 22.45" = alloca i32, align 4
  %"control value 22.46" = alloca ptr, align 4
  %"control value 22.47" = alloca i64, align 8
  %"control value 22.48" = alloca i32, align 4
  %"control value 22.49" = alloca i32, align 4
  %"control value 22.50" = alloca i32, align 4
  %"control value 22.51" = alloca i64, align 8
  %"control value 22.52" = alloca i8, align 1
  %"control value 22.53" = alloca i64, align 8
  %"control value 22.54" = alloca i32, align 4
  %"control value 22.55" = alloca i32, align 4
  %"control value 22.56" = alloca ptr, align 4
  %"control value 22.57" = alloca i32, align 4
  %"control value 22.58" = alloca i32, align 4
  %"control value 22.59" = alloca i32, align 4
  %"control value 22.60" = alloca i8, align 1
  %"control value 22.61" = alloca ptr, align 4
  %"control value 22.62" = alloca ptr, align 4
  %"control value 22.63" = alloca ptr, align 4
  %"control value 22.64" = alloca i32, align 4
  %"control value 22.65" = alloca i32, align 4
  %"control value 22.66" = alloca ptr, align 4
  %"control value 22.67" = alloca i32, align 4
  %"control value 22.68" = alloca ptr, align 4
  %"control value 22.69" = alloca i32, align 4
  %"control value 22.70" = alloca i32, align 4
  %"control value 22.71" = alloca i8, align 1
  %"control value 22.72" = alloca i8, align 1
  %"control value 22.73" = alloca ptr, align 4
  %"control value 22.74" = alloca i32, align 4
  %"control value 22.75" = alloca i32, align 4
  %"control value 22.76" = alloca ptr, align 4
  %"control value 22.77" = alloca i32, align 4
  %"control value 22.78" = alloca i32, align 4
  %"control value 22.79" = alloca i32, align 4
  %"control value 22.80" = alloca ptr, align 4
  %"control value 22.81" = alloca ptr, align 4
  %"control value 22.82" = alloca i32, align 4
  %"control value 22.83" = alloca i32, align 4
  %"control value 22.84" = alloca i32, align 4
  %"control value 22.85" = alloca i32, align 4
  %"control value 22.86" = alloca i8, align 1
  %"control value 22.87" = alloca i8, align 1
  %"control value 22.88" = alloca ptr, align 4
  %"control value 22.89" = alloca i32, align 4
  %"control value 22.90" = alloca ptr, align 4
  %"control value 22.91" = alloca ptr, align 4
  %"control value 22.92" = alloca i32, align 4
  %"control value 22.93" = alloca i32, align 4
  %"control value 22.94" = alloca ptr, align 4
  %"control value 22.95" = alloca ptr, align 4
  %"control value 22.96" = alloca i32, align 4
  %"control value 22.97" = alloca i32, align 4
  %"control value 22.98" = alloca i32, align 4
  store ptr %0, ptr %value, align 1
  store i32 %1, ptr %count, align 1
  %2 = load ptr, ptr %value, align 1
  store ptr %2, ptr %"control value 22.0", align 1
  %3 = load ptr, ptr %"control value 22.0", align 1
  %4 = getelementptr i8, ptr %3, i32 2048
  %5 = load i32, ptr %4, align 1
  store i32 %5, ptr %"control value 22.1", align 1
  %6 = load i32, ptr %"control value 22.1", align 1
  %7 = icmp eq i32 %6, 0
  %8 = zext i1 %7 to i8
  store i8 %8, ptr %"control value 22.2", align 1
  %9 = load i8, ptr %"control value 22.2", align 1
  store i8 %9, ptr %"control value 22.3", align 1
  %10 = load i8, ptr %"control value 22.2", align 1
  %11 = icmp ne i8 %10, 0
  br i1 %11, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  br label %if.end

if.else:                                          ; preds = %entry
  %12 = load i32, ptr %count, align 1
  store i32 %12, ptr %"control value 22.4", align 1
  %13 = load i32, ptr %"control value 22.4", align 1
  %14 = icmp eq i32 %13, 0
  %15 = zext i1 %14 to i8
  store i8 %15, ptr %"control value 22.5", align 1
  %16 = load i8, ptr %"control value 22.5", align 1
  store i8 %16, ptr %"control value 22.3", align 1
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %17 = load i8, ptr %"control value 22.3", align 1
  %18 = icmp ne i8 %17, 0
  br i1 %18, label %if.body2, label %if.else3

if.body2:                                         ; preds = %if.end
  ret void

if.else3:                                         ; preds = %if.end
  br label %if.end4

if.end4:                                          ; preds = %if.else3
  %19 = load i32, ptr %count, align 1
  store i32 %19, ptr %"control value 22.6", align 1
  store i32 32, ptr %"control value 22.7", align 1
  %20 = load i32, ptr %"control value 22.6", align 1
  %21 = load i32, ptr %"control value 22.7", align 1
  %22 = icmp ne i32 %21, 0
  br i1 %22, label %valid, label %error

valid:                                            ; preds = %if.end4
  %23 = udiv i32 %20, %21
  store i32 %23, ptr %"control value 22.8", align 1
  %24 = load i32, ptr %"control value 22.8", align 1
  %25 = zext i32 %24 to i64
  %26 = icmp ule i64 %25, 4294967295
  %27 = and i1 true, %26
  br i1 %27, label %valid5, label %error6

error:                                            ; preds = %if.end4
  call void @tower_trap(ptr @51, i32 35641)
  unreachable

valid5:                                           ; preds = %valid
  store i32 %24, ptr %"control value 22.9", align 1
  %28 = load i32, ptr %"control value 22.9", align 1
  store i32 %28, ptr %words, align 1
  %29 = load i32, ptr %count, align 1
  store i32 %29, ptr %"control value 22.10", align 1
  store i32 32, ptr %"control value 22.11", align 1
  %30 = load i32, ptr %"control value 22.10", align 1
  %31 = load i32, ptr %"control value 22.11", align 1
  %32 = icmp ne i32 %31, 0
  br i1 %32, label %valid7, label %error8

error6:                                           ; preds = %valid
  call void @tower_trap(ptr @52, i32 35641)
  unreachable

valid7:                                           ; preds = %valid5
  %33 = urem i32 %30, %31
  store i32 %33, ptr %"control value 22.12", align 1
  %34 = load i32, ptr %"control value 22.12", align 1
  store i32 %34, ptr %bits_count, align 1
  %35 = load ptr, ptr %value, align 1
  store ptr %35, ptr %"control value 22.13", align 1
  %36 = load ptr, ptr %"control value 22.13", align 1
  %37 = getelementptr i8, ptr %36, i32 2048
  %38 = load i32, ptr %37, align 1
  store i32 %38, ptr %"control value 22.14", align 1
  %39 = load i32, ptr %words, align 1
  store i32 %39, ptr %"control value 22.15", align 1
  %40 = load i32, ptr %"control value 22.14", align 1
  %41 = load i32, ptr %"control value 22.15", align 1
  %42 = add i32 %40, %41
  store i32 %42, ptr %"control value 22.16", align 1
  %43 = load i32, ptr %"control value 22.16", align 1
  %44 = add i32 %43, 1
  store i32 %44, ptr %"control value 22.17", align 1
  store i32 512, ptr %"control value 22.18", align 1
  %45 = load i32, ptr %"control value 22.17", align 1
  %46 = load i32, ptr %"control value 22.18", align 1
  %47 = icmp ugt i32 %45, %46
  %48 = zext i1 %47 to i8
  store i8 %48, ptr %"control value 22.19", align 1
  %49 = load i8, ptr %"control value 22.19", align 1
  %50 = icmp ne i8 %49, 0
  br i1 %50, label %if.body9, label %if.else10

error8:                                           ; preds = %valid5
  call void @tower_trap(ptr @53, i32 35641)
  unreachable

if.body9:                                         ; preds = %valid7
  call void @tower_trap(ptr @tower.string.3, i32 0)
  unreachable

if.else10:                                        ; preds = %valid7
  br label %if.end11

if.end11:                                         ; preds = %if.else10
  store i32 0, ptr %carry, align 1
  store i32 0, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end14, %if.end11
  %51 = load i32, ptr %i, align 1
  store i32 %51, ptr %"control value 22.20", align 1
  %52 = load ptr, ptr %value, align 1
  store ptr %52, ptr %"control value 22.21", align 1
  %53 = load ptr, ptr %"control value 22.21", align 1
  %54 = getelementptr i8, ptr %53, i32 2048
  %55 = load i32, ptr %54, align 1
  store i32 %55, ptr %"control value 22.22", align 1
  %56 = load i32, ptr %"control value 22.20", align 1
  %57 = load i32, ptr %"control value 22.22", align 1
  %58 = icmp ult i32 %56, %57
  %59 = zext i1 %58 to i8
  store i8 %59, ptr %"control value 22.23", align 1
  %60 = load i8, ptr %"control value 22.23", align 1
  store i8 %60, ptr %"control check 22.0", align 1
  %61 = load i8, ptr %"control check 22.0", align 1
  store i8 %61, ptr %"control value 22.24", align 1
  %62 = load i8, ptr %"control value 22.24", align 1
  %63 = icmp ne i8 %62, 0
  br i1 %63, label %if.body12, label %if.else13

loop.end:                                         ; preds = %if.else13
  %64 = load i32, ptr %carry, align 1
  store i32 %64, ptr %"control value 22.59", align 1
  %65 = load i32, ptr %"control value 22.59", align 1
  %66 = icmp ne i32 %65, 0
  %67 = zext i1 %66 to i8
  store i8 %67, ptr %"control value 22.60", align 1
  %68 = load i8, ptr %"control value 22.60", align 1
  %69 = icmp ne i8 %68, 0
  br i1 %69, label %if.body31, label %if.else32

if.body12:                                        ; preds = %loop
  %70 = load ptr, ptr %value, align 1
  store ptr %70, ptr %"control value 22.25", align 1
  %71 = load i32, ptr %i, align 1
  store i32 %71, ptr %"control value 22.26", align 1
  %72 = load ptr, ptr %"control value 22.25", align 1
  %73 = getelementptr i8, ptr %72, i32 0
  %74 = load i32, ptr %"control value 22.26", align 1
  %75 = mul i32 %74, 4
  %76 = getelementptr i8, ptr %73, i32 %75
  %77 = load i32, ptr %76, align 1
  store i32 %77, ptr %"control value 22.27", align 1
  %78 = load i32, ptr %"control value 22.27", align 1
  %79 = zext i32 %78 to i64
  store i64 %79, ptr %"control value 22.28", align 1
  %80 = load i32, ptr %bits_count, align 1
  store i32 %80, ptr %"control value 22.29", align 1
  %81 = load i32, ptr %"control value 22.29", align 1
  %82 = and i32 %81, 63
  store i32 %82, ptr %"control value 22.30", align 1
  %83 = load i32, ptr %"control value 22.30", align 1
  store i32 %83, ptr %"control value 22.31", align 1
  %84 = load i64, ptr %"control value 22.28", align 1
  store i64 %84, ptr %"control value 22.32", align 1
  br label %loop15

if.else13:                                        ; preds = %loop
  br label %loop.end

if.end14:                                         ; preds = %valid29
  store ptr %i, ptr %"control value 22.56", align 1
  %85 = load ptr, ptr %"control value 22.56", align 1
  %86 = load i32, ptr %85, align 1
  store i32 %86, ptr %"control value 22.57", align 1
  %87 = load i32, ptr %"control value 22.57", align 1
  %88 = add i32 %87, 1
  store i32 %88, ptr %"control value 22.58", align 1
  %89 = load ptr, ptr %"control value 22.56", align 1
  %90 = load i32, ptr %"control value 22.58", align 1
  store i32 %90, ptr %89, align 1
  br label %loop

loop15:                                           ; preds = %if.end19, %if.body12
  %91 = load i32, ptr %"control value 22.31", align 1
  %92 = icmp eq i32 %91, 0
  %93 = zext i1 %92 to i8
  store i8 %93, ptr %"control value 22.33", align 1
  %94 = load i8, ptr %"control value 22.33", align 1
  %95 = icmp ne i8 %94, 0
  br i1 %95, label %if.body17, label %if.else18

loop.end16:                                       ; preds = %if.body17
  %96 = load i32, ptr %carry, align 1
  store i32 %96, ptr %"control value 22.36", align 1
  %97 = load i32, ptr %"control value 22.36", align 1
  %98 = zext i32 %97 to i64
  store i64 %98, ptr %"control value 22.37", align 1
  %99 = load i64, ptr %"control value 22.32", align 1
  %100 = load i64, ptr %"control value 22.37", align 1
  %101 = or i64 %99, %100
  store i64 %101, ptr %"control value 22.38", align 1
  %102 = load i64, ptr %"control value 22.38", align 1
  store i64 %102, ptr %combined, align 1
  %103 = load ptr, ptr %value, align 1
  store ptr %103, ptr %"control value 22.39", align 1
  %104 = load i32, ptr %i, align 1
  store i32 %104, ptr %"control value 22.40", align 1
  %105 = load ptr, ptr %"control value 22.39", align 1
  %106 = getelementptr i8, ptr %105, i32 0
  %107 = load i32, ptr %"control value 22.40", align 1
  %108 = mul i32 %107, 4
  %109 = getelementptr i8, ptr %106, i32 %108
  store ptr %109, ptr %"control value 22.41", align 1
  %110 = load i64, ptr %combined, align 1
  store i64 %110, ptr %"control value 22.42", align 1
  store i64 4294967295, ptr %"control value 22.43", align 1
  %111 = load i64, ptr %"control value 22.42", align 1
  %112 = load i64, ptr %"control value 22.43", align 1
  %113 = and i64 %111, %112
  store i64 %113, ptr %"control value 22.44", align 1
  %114 = load i64, ptr %"control value 22.44", align 1
  %115 = icmp ule i64 %114, 4294967295
  %116 = and i1 true, %115
  br i1 %116, label %valid20, label %error21

if.body17:                                        ; preds = %loop15
  br label %loop.end16

if.else18:                                        ; preds = %loop15
  br label %if.end19

if.end19:                                         ; preds = %if.else18
  %117 = load i64, ptr %"control value 22.32", align 1
  %118 = mul i64 %117, 2
  store i64 %118, ptr %"control value 22.34", align 1
  %119 = load i64, ptr %"control value 22.34", align 1
  store i64 %119, ptr %"control value 22.32", align 1
  %120 = load i32, ptr %"control value 22.31", align 1
  %121 = sub i32 %120, 1
  store i32 %121, ptr %"control value 22.35", align 1
  %122 = load i32, ptr %"control value 22.35", align 1
  store i32 %122, ptr %"control value 22.31", align 1
  br label %loop15

valid20:                                          ; preds = %loop.end16
  %123 = trunc i64 %114 to i32
  store i32 %123, ptr %"control value 22.45", align 1
  %124 = load ptr, ptr %"control value 22.41", align 1
  %125 = load i32, ptr %"control value 22.45", align 1
  store i32 %125, ptr %124, align 1
  store ptr %carry, ptr %"control value 22.46", align 1
  %126 = load i64, ptr %combined, align 1
  store i64 %126, ptr %"control value 22.47", align 1
  store i32 32, ptr %"control value 22.48", align 1
  %127 = load i32, ptr %"control value 22.48", align 1
  %128 = and i32 %127, 63
  store i32 %128, ptr %"control value 22.49", align 1
  %129 = load i32, ptr %"control value 22.49", align 1
  store i32 %129, ptr %"control value 22.50", align 1
  %130 = load i64, ptr %"control value 22.47", align 1
  store i64 %130, ptr %"control value 22.51", align 1
  br label %loop22

error21:                                          ; preds = %loop.end16
  call void @tower_trap(ptr @54, i32 35962)
  unreachable

loop22:                                           ; preds = %valid27, %valid20
  %131 = load i32, ptr %"control value 22.50", align 1
  %132 = icmp eq i32 %131, 0
  %133 = zext i1 %132 to i8
  store i8 %133, ptr %"control value 22.52", align 1
  %134 = load i8, ptr %"control value 22.52", align 1
  %135 = icmp ne i8 %134, 0
  br i1 %135, label %if.body24, label %if.else25

loop.end23:                                       ; preds = %if.body24
  %136 = load i64, ptr %"control value 22.51", align 1
  %137 = icmp ule i64 %136, 4294967295
  %138 = and i1 true, %137
  br i1 %138, label %valid29, label %error30

if.body24:                                        ; preds = %loop22
  br label %loop.end23

if.else25:                                        ; preds = %loop22
  br label %if.end26

if.end26:                                         ; preds = %if.else25
  %139 = load i64, ptr %"control value 22.51", align 1
  br i1 true, label %valid27, label %error28

valid27:                                          ; preds = %if.end26
  %140 = udiv i64 %139, 2
  store i64 %140, ptr %"control value 22.53", align 1
  %141 = load i64, ptr %"control value 22.53", align 1
  store i64 %141, ptr %"control value 22.51", align 1
  %142 = load i32, ptr %"control value 22.50", align 1
  %143 = sub i32 %142, 1
  store i32 %143, ptr %"control value 22.54", align 1
  %144 = load i32, ptr %"control value 22.54", align 1
  store i32 %144, ptr %"control value 22.50", align 1
  br label %loop22

error28:                                          ; preds = %if.end26
  call void @tower_trap(ptr @55, i32 35962)
  unreachable

valid29:                                          ; preds = %loop.end23
  %145 = trunc i64 %136 to i32
  store i32 %145, ptr %"control value 22.55", align 1
  %146 = load ptr, ptr %"control value 22.46", align 1
  %147 = load i32, ptr %"control value 22.55", align 1
  store i32 %147, ptr %146, align 1
  br label %if.end14

error30:                                          ; preds = %loop.end23
  call void @tower_trap(ptr @56, i32 35962)
  unreachable

if.body31:                                        ; preds = %loop.end
  %148 = load ptr, ptr %value, align 1
  store ptr %148, ptr %"control value 22.61", align 1
  %149 = load ptr, ptr %value, align 1
  store ptr %149, ptr %"control value 22.62", align 1
  %150 = load ptr, ptr %"control value 22.62", align 1
  %151 = getelementptr i8, ptr %150, i32 2048
  store ptr %151, ptr %"control value 22.63", align 1
  %152 = load ptr, ptr %"control value 22.63", align 1
  %153 = load i32, ptr %152, align 1
  store i32 %153, ptr %"control value 22.64", align 1
  %154 = load i32, ptr %"control value 22.64", align 1
  %155 = add i32 %154, 1
  store i32 %155, ptr %"control value 22.65", align 1
  %156 = load ptr, ptr %"control value 22.63", align 1
  %157 = load i32, ptr %"control value 22.65", align 1
  store i32 %157, ptr %156, align 1
  %158 = load ptr, ptr %"control value 22.61", align 1
  %159 = getelementptr i8, ptr %158, i32 0
  %160 = load i32, ptr %"control value 22.64", align 1
  %161 = mul i32 %160, 4
  %162 = getelementptr i8, ptr %159, i32 %161
  store ptr %162, ptr %"control value 22.66", align 1
  %163 = load i32, ptr %carry, align 1
  store i32 %163, ptr %"control value 22.67", align 1
  %164 = load ptr, ptr %"control value 22.66", align 1
  %165 = load i32, ptr %"control value 22.67", align 1
  store i32 %165, ptr %164, align 1
  br label %if.end33

if.else32:                                        ; preds = %loop.end
  br label %if.end33

if.end33:                                         ; preds = %if.else32, %if.body31
  %166 = load ptr, ptr %value, align 1
  store ptr %166, ptr %"control value 22.68", align 1
  %167 = load ptr, ptr %"control value 22.68", align 1
  %168 = getelementptr i8, ptr %167, i32 2048
  %169 = load i32, ptr %168, align 1
  store i32 %169, ptr %"control value 22.69", align 1
  %170 = load i32, ptr %"control value 22.69", align 1
  store i32 %170, ptr %index, align 1
  br label %loop34

loop34:                                           ; preds = %if.end38, %if.end33
  %171 = load i32, ptr %index, align 1
  store i32 %171, ptr %"control value 22.70", align 1
  %172 = load i32, ptr %"control value 22.70", align 1
  %173 = icmp ne i32 %172, 0
  %174 = zext i1 %173 to i8
  store i8 %174, ptr %"control value 22.71", align 1
  %175 = load i8, ptr %"control value 22.71", align 1
  store i8 %175, ptr %"control check 22.1", align 1
  %176 = load i8, ptr %"control check 22.1", align 1
  store i8 %176, ptr %"control value 22.72", align 1
  %177 = load i8, ptr %"control value 22.72", align 1
  %178 = icmp ne i8 %177, 0
  br i1 %178, label %if.body36, label %if.else37

loop.end35:                                       ; preds = %if.else37
  store i32 0, ptr %i1, align 1
  br label %loop39

if.body36:                                        ; preds = %loop34
  store ptr %index, ptr %"control value 22.73", align 1
  %179 = load ptr, ptr %"control value 22.73", align 1
  %180 = load i32, ptr %179, align 1
  store i32 %180, ptr %"control value 22.74", align 1
  %181 = load i32, ptr %"control value 22.74", align 1
  %182 = sub i32 %181, 1
  store i32 %182, ptr %"control value 22.75", align 1
  %183 = load ptr, ptr %"control value 22.73", align 1
  %184 = load i32, ptr %"control value 22.75", align 1
  store i32 %184, ptr %183, align 1
  %185 = load ptr, ptr %value, align 1
  store ptr %185, ptr %"control value 22.76", align 1
  %186 = load i32, ptr %index, align 1
  store i32 %186, ptr %"control value 22.77", align 1
  %187 = load i32, ptr %words, align 1
  store i32 %187, ptr %"control value 22.78", align 1
  %188 = load i32, ptr %"control value 22.77", align 1
  %189 = load i32, ptr %"control value 22.78", align 1
  %190 = add i32 %188, %189
  store i32 %190, ptr %"control value 22.79", align 1
  %191 = load ptr, ptr %"control value 22.76", align 1
  %192 = getelementptr i8, ptr %191, i32 0
  %193 = load i32, ptr %"control value 22.79", align 1
  %194 = mul i32 %193, 4
  %195 = getelementptr i8, ptr %192, i32 %194
  store ptr %195, ptr %"control value 22.80", align 1
  %196 = load ptr, ptr %value, align 1
  store ptr %196, ptr %"control value 22.81", align 1
  %197 = load i32, ptr %index, align 1
  store i32 %197, ptr %"control value 22.82", align 1
  %198 = load ptr, ptr %"control value 22.81", align 1
  %199 = getelementptr i8, ptr %198, i32 0
  %200 = load i32, ptr %"control value 22.82", align 1
  %201 = mul i32 %200, 4
  %202 = getelementptr i8, ptr %199, i32 %201
  %203 = load i32, ptr %202, align 1
  store i32 %203, ptr %"control value 22.83", align 1
  %204 = load ptr, ptr %"control value 22.80", align 1
  %205 = load i32, ptr %"control value 22.83", align 1
  store i32 %205, ptr %204, align 1
  br label %if.end38

if.else37:                                        ; preds = %loop34
  br label %loop.end35

if.end38:                                         ; preds = %if.body36
  br label %loop34

loop39:                                           ; preds = %if.end43, %loop.end35
  %206 = load i32, ptr %i1, align 1
  store i32 %206, ptr %"control value 22.84", align 1
  %207 = load i32, ptr %words, align 1
  store i32 %207, ptr %"control value 22.85", align 1
  %208 = load i32, ptr %"control value 22.84", align 1
  %209 = load i32, ptr %"control value 22.85", align 1
  %210 = icmp ult i32 %208, %209
  %211 = zext i1 %210 to i8
  store i8 %211, ptr %"control value 22.86", align 1
  %212 = load i8, ptr %"control value 22.86", align 1
  store i8 %212, ptr %"control check 22.2", align 1
  %213 = load i8, ptr %"control check 22.2", align 1
  store i8 %213, ptr %"control value 22.87", align 1
  %214 = load i8, ptr %"control value 22.87", align 1
  %215 = icmp ne i8 %214, 0
  br i1 %215, label %if.body41, label %if.else42

loop.end40:                                       ; preds = %if.else42
  %216 = load ptr, ptr %value, align 1
  store ptr %216, ptr %"control value 22.94", align 1
  %217 = load ptr, ptr %"control value 22.94", align 1
  %218 = getelementptr i8, ptr %217, i32 2048
  store ptr %218, ptr %"control value 22.95", align 1
  %219 = load ptr, ptr %"control value 22.95", align 1
  %220 = load i32, ptr %219, align 1
  store i32 %220, ptr %"control value 22.96", align 1
  %221 = load i32, ptr %words, align 1
  store i32 %221, ptr %"control value 22.97", align 1
  %222 = load i32, ptr %"control value 22.96", align 1
  %223 = load i32, ptr %"control value 22.97", align 1
  %224 = add i32 %222, %223
  store i32 %224, ptr %"control value 22.98", align 1
  %225 = load ptr, ptr %"control value 22.95", align 1
  %226 = load i32, ptr %"control value 22.98", align 1
  store i32 %226, ptr %225, align 1
  ret void

if.body41:                                        ; preds = %loop39
  %227 = load ptr, ptr %value, align 1
  store ptr %227, ptr %"control value 22.88", align 1
  %228 = load i32, ptr %i1, align 1
  store i32 %228, ptr %"control value 22.89", align 1
  %229 = load ptr, ptr %"control value 22.88", align 1
  %230 = getelementptr i8, ptr %229, i32 0
  %231 = load i32, ptr %"control value 22.89", align 1
  %232 = mul i32 %231, 4
  %233 = getelementptr i8, ptr %230, i32 %232
  store ptr %233, ptr %"control value 22.90", align 1
  %234 = load ptr, ptr %"control value 22.90", align 1
  store i32 0, ptr %234, align 1
  br label %if.end43

if.else42:                                        ; preds = %loop39
  br label %loop.end40

if.end43:                                         ; preds = %if.body41
  store ptr %i1, ptr %"control value 22.91", align 1
  %235 = load ptr, ptr %"control value 22.91", align 1
  %236 = load i32, ptr %235, align 1
  store i32 %236, ptr %"control value 22.92", align 1
  %237 = load i32, ptr %"control value 22.92", align 1
  %238 = add i32 %237, 1
  store i32 %238, ptr %"control value 22.93", align 1
  %239 = load ptr, ptr %"control value 22.91", align 1
  %240 = load i32, ptr %"control value 22.93", align 1
  store i32 %240, ptr %239, align 1
  br label %loop39
}

define internal zeroext i8 @tower.fn.float_big_decimal(ptr %0) {
entry:
  %value = alloca ptr, align 4
  %carry = alloca i64, align 8
  %i = alloca i32, align 4
  %"control check 26.0" = alloca i8, align 1
  %number = alloca i64, align 8
  %"control value 26.0" = alloca ptr, align 4
  %"control value 26.1" = alloca i32, align 4
  %"control value 26.2" = alloca i32, align 4
  %"control value 26.3" = alloca i8, align 1
  %"control value 26.4" = alloca i8, align 1
  %"control value 26.5" = alloca ptr, align 4
  %"control value 26.6" = alloca i32, align 4
  %"control value 26.7" = alloca i32, align 4
  %"control value 26.8" = alloca i64, align 8
  %"control value 26.9" = alloca i32, align 4
  %"control value 26.10" = alloca i32, align 4
  %"control value 26.11" = alloca i32, align 4
  %"control value 26.12" = alloca i64, align 8
  %"control value 26.13" = alloca i8, align 1
  %"control value 26.14" = alloca i64, align 8
  %"control value 26.15" = alloca i32, align 4
  %"control value 26.16" = alloca ptr, align 4
  %"control value 26.17" = alloca i32, align 4
  %"control value 26.18" = alloca i32, align 4
  %"control value 26.19" = alloca i64, align 8
  %"control value 26.20" = alloca i64, align 8
  %"control value 26.21" = alloca ptr, align 4
  %"control value 26.22" = alloca i32, align 4
  %"control value 26.23" = alloca ptr, align 4
  %"control value 26.24" = alloca i64, align 8
  %"control value 26.25" = alloca i32, align 4
  %"control value 26.26" = alloca i64, align 8
  %"control value 26.27" = alloca i64, align 8
  %"control value 26.28" = alloca i32, align 4
  %"control value 26.29" = alloca ptr, align 4
  %"control value 26.30" = alloca i64, align 8
  %"control value 26.31" = alloca i32, align 4
  %"control value 26.32" = alloca i64, align 8
  %"control value 26.33" = alloca i64, align 8
  %"control value 26.34" = alloca ptr, align 4
  %"control value 26.35" = alloca i32, align 4
  %"control value 26.36" = alloca i8, align 1
  %"control value 26.37" = alloca i8, align 1
  %"control value 26.38" = alloca ptr, align 4
  %"control value 26.39" = alloca ptr, align 4
  %"control value 26.40" = alloca i32, align 4
  %"control value 26.41" = alloca i32, align 4
  %"control value 26.42" = alloca i32, align 4
  %"control value 26.43" = alloca i8, align 1
  %"control value 26.44" = alloca ptr, align 4
  %"control value 26.45" = alloca ptr, align 4
  %"control value 26.46" = alloca i32, align 4
  %"control value 26.47" = alloca i32, align 4
  %"control value 26.48" = alloca i8, align 1
  %"control value 26.49" = alloca i64, align 8
  %"control value 26.50" = alloca i8, align 1
  %"control value 26.51" = alloca i8, align 1
  store ptr %0, ptr %value, align 1
  store i64 0, ptr %carry, align 1
  %1 = load ptr, ptr %value, align 1
  store ptr %1, ptr %"control value 26.0", align 1
  %2 = load ptr, ptr %"control value 26.0", align 1
  %3 = getelementptr i8, ptr %2, i32 2048
  %4 = load i32, ptr %3, align 1
  store i32 %4, ptr %"control value 26.1", align 1
  %5 = load i32, ptr %"control value 26.1", align 1
  store i32 %5, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end, %entry
  %6 = load i32, ptr %i, align 1
  store i32 %6, ptr %"control value 26.2", align 1
  %7 = load i32, ptr %"control value 26.2", align 1
  %8 = icmp ne i32 %7, 0
  %9 = zext i1 %8 to i8
  store i8 %9, ptr %"control value 26.3", align 1
  %10 = load i8, ptr %"control value 26.3", align 1
  store i8 %10, ptr %"control check 26.0", align 1
  %11 = load i8, ptr %"control check 26.0", align 1
  store i8 %11, ptr %"control value 26.4", align 1
  %12 = load i8, ptr %"control value 26.4", align 1
  %13 = icmp ne i8 %12, 0
  br i1 %13, label %if.body, label %if.else

loop.end:                                         ; preds = %if.else
  %14 = load ptr, ptr %value, align 1
  store ptr %14, ptr %"control value 26.34", align 1
  %15 = load ptr, ptr %"control value 26.34", align 1
  %16 = getelementptr i8, ptr %15, i32 2048
  %17 = load i32, ptr %16, align 1
  store i32 %17, ptr %"control value 26.35", align 1
  %18 = load i32, ptr %"control value 26.35", align 1
  %19 = icmp ne i32 %18, 0
  %20 = zext i1 %19 to i8
  store i8 %20, ptr %"control value 26.36", align 1
  %21 = load i8, ptr %"control value 26.36", align 1
  store i8 %21, ptr %"control value 26.37", align 1
  %22 = load i8, ptr %"control value 26.36", align 1
  %23 = icmp ne i8 %22, 0
  br i1 %23, label %if.body10, label %if.else11

if.body:                                          ; preds = %loop
  store ptr %i, ptr %"control value 26.5", align 1
  %24 = load ptr, ptr %"control value 26.5", align 1
  %25 = load i32, ptr %24, align 1
  store i32 %25, ptr %"control value 26.6", align 1
  %26 = load i32, ptr %"control value 26.6", align 1
  %27 = sub i32 %26, 1
  store i32 %27, ptr %"control value 26.7", align 1
  %28 = load ptr, ptr %"control value 26.5", align 1
  %29 = load i32, ptr %"control value 26.7", align 1
  store i32 %29, ptr %28, align 1
  %30 = load i64, ptr %carry, align 1
  store i64 %30, ptr %"control value 26.8", align 1
  store i32 32, ptr %"control value 26.9", align 1
  %31 = load i32, ptr %"control value 26.9", align 1
  %32 = and i32 %31, 63
  store i32 %32, ptr %"control value 26.10", align 1
  %33 = load i32, ptr %"control value 26.10", align 1
  store i32 %33, ptr %"control value 26.11", align 1
  %34 = load i64, ptr %"control value 26.8", align 1
  store i64 %34, ptr %"control value 26.12", align 1
  br label %loop1

if.else:                                          ; preds = %loop
  br label %loop.end

if.end:                                           ; preds = %valid8
  br label %loop

loop1:                                            ; preds = %if.end5, %if.body
  %35 = load i32, ptr %"control value 26.11", align 1
  %36 = icmp eq i32 %35, 0
  %37 = zext i1 %36 to i8
  store i8 %37, ptr %"control value 26.13", align 1
  %38 = load i8, ptr %"control value 26.13", align 1
  %39 = icmp ne i8 %38, 0
  br i1 %39, label %if.body3, label %if.else4

loop.end2:                                        ; preds = %if.body3
  %40 = load ptr, ptr %value, align 1
  store ptr %40, ptr %"control value 26.16", align 1
  %41 = load i32, ptr %i, align 1
  store i32 %41, ptr %"control value 26.17", align 1
  %42 = load ptr, ptr %"control value 26.16", align 1
  %43 = getelementptr i8, ptr %42, i32 0
  %44 = load i32, ptr %"control value 26.17", align 1
  %45 = mul i32 %44, 4
  %46 = getelementptr i8, ptr %43, i32 %45
  %47 = load i32, ptr %46, align 1
  store i32 %47, ptr %"control value 26.18", align 1
  %48 = load i32, ptr %"control value 26.18", align 1
  %49 = zext i32 %48 to i64
  store i64 %49, ptr %"control value 26.19", align 1
  %50 = load i64, ptr %"control value 26.12", align 1
  %51 = load i64, ptr %"control value 26.19", align 1
  %52 = or i64 %50, %51
  store i64 %52, ptr %"control value 26.20", align 1
  %53 = load i64, ptr %"control value 26.20", align 1
  store i64 %53, ptr %number, align 1
  %54 = load ptr, ptr %value, align 1
  store ptr %54, ptr %"control value 26.21", align 1
  %55 = load i32, ptr %i, align 1
  store i32 %55, ptr %"control value 26.22", align 1
  %56 = load ptr, ptr %"control value 26.21", align 1
  %57 = getelementptr i8, ptr %56, i32 0
  %58 = load i32, ptr %"control value 26.22", align 1
  %59 = mul i32 %58, 4
  %60 = getelementptr i8, ptr %57, i32 %59
  store ptr %60, ptr %"control value 26.23", align 1
  %61 = load i64, ptr %number, align 1
  store i64 %61, ptr %"control value 26.24", align 1
  store i32 10, ptr %"control value 26.25", align 1
  %62 = load i32, ptr %"control value 26.25", align 1
  %63 = zext i32 %62 to i64
  store i64 %63, ptr %"control value 26.26", align 1
  %64 = load i64, ptr %"control value 26.24", align 1
  %65 = load i64, ptr %"control value 26.26", align 1
  %66 = icmp ne i64 %65, 0
  br i1 %66, label %valid, label %error

if.body3:                                         ; preds = %loop1
  br label %loop.end2

if.else4:                                         ; preds = %loop1
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  %67 = load i64, ptr %"control value 26.12", align 1
  %68 = mul i64 %67, 2
  store i64 %68, ptr %"control value 26.14", align 1
  %69 = load i64, ptr %"control value 26.14", align 1
  store i64 %69, ptr %"control value 26.12", align 1
  %70 = load i32, ptr %"control value 26.11", align 1
  %71 = sub i32 %70, 1
  store i32 %71, ptr %"control value 26.15", align 1
  %72 = load i32, ptr %"control value 26.15", align 1
  store i32 %72, ptr %"control value 26.11", align 1
  br label %loop1

valid:                                            ; preds = %loop.end2
  %73 = udiv i64 %64, %65
  store i64 %73, ptr %"control value 26.27", align 1
  %74 = load i64, ptr %"control value 26.27", align 1
  %75 = icmp ule i64 %74, 4294967295
  %76 = and i1 true, %75
  br i1 %76, label %valid6, label %error7

error:                                            ; preds = %loop.end2
  call void @tower_trap(ptr @57, i32 37644)
  unreachable

valid6:                                           ; preds = %valid
  %77 = trunc i64 %74 to i32
  store i32 %77, ptr %"control value 26.28", align 1
  %78 = load ptr, ptr %"control value 26.23", align 1
  %79 = load i32, ptr %"control value 26.28", align 1
  store i32 %79, ptr %78, align 1
  store ptr %carry, ptr %"control value 26.29", align 1
  %80 = load i64, ptr %number, align 1
  store i64 %80, ptr %"control value 26.30", align 1
  store i32 10, ptr %"control value 26.31", align 1
  %81 = load i32, ptr %"control value 26.31", align 1
  %82 = zext i32 %81 to i64
  store i64 %82, ptr %"control value 26.32", align 1
  %83 = load i64, ptr %"control value 26.30", align 1
  %84 = load i64, ptr %"control value 26.32", align 1
  %85 = icmp ne i64 %84, 0
  br i1 %85, label %valid8, label %error9

error7:                                           ; preds = %valid
  call void @tower_trap(ptr @58, i32 37644)
  unreachable

valid8:                                           ; preds = %valid6
  %86 = urem i64 %83, %84
  store i64 %86, ptr %"control value 26.33", align 1
  %87 = load ptr, ptr %"control value 26.29", align 1
  %88 = load i64, ptr %"control value 26.33", align 1
  store i64 %88, ptr %87, align 1
  br label %if.end

error9:                                           ; preds = %valid6
  call void @tower_trap(ptr @59, i32 37644)
  unreachable

if.body10:                                        ; preds = %loop.end
  %89 = load ptr, ptr %value, align 1
  store ptr %89, ptr %"control value 26.38", align 1
  %90 = load ptr, ptr %value, align 1
  store ptr %90, ptr %"control value 26.39", align 1
  %91 = load ptr, ptr %"control value 26.39", align 1
  %92 = getelementptr i8, ptr %91, i32 2048
  %93 = load i32, ptr %92, align 1
  store i32 %93, ptr %"control value 26.40", align 1
  %94 = load i32, ptr %"control value 26.40", align 1
  %95 = sub i32 %94, 1
  store i32 %95, ptr %"control value 26.41", align 1
  %96 = load ptr, ptr %"control value 26.38", align 1
  %97 = getelementptr i8, ptr %96, i32 0
  %98 = load i32, ptr %"control value 26.41", align 1
  %99 = mul i32 %98, 4
  %100 = getelementptr i8, ptr %97, i32 %99
  %101 = load i32, ptr %100, align 1
  store i32 %101, ptr %"control value 26.42", align 1
  %102 = load i32, ptr %"control value 26.42", align 1
  %103 = icmp eq i32 %102, 0
  %104 = zext i1 %103 to i8
  store i8 %104, ptr %"control value 26.43", align 1
  %105 = load i8, ptr %"control value 26.43", align 1
  store i8 %105, ptr %"control value 26.37", align 1
  br label %if.end12

if.else11:                                        ; preds = %loop.end
  br label %if.end12

if.end12:                                         ; preds = %if.else11, %if.body10
  %106 = load i8, ptr %"control value 26.37", align 1
  %107 = icmp ne i8 %106, 0
  br i1 %107, label %if.body13, label %if.else14

if.body13:                                        ; preds = %if.end12
  %108 = load ptr, ptr %value, align 1
  store ptr %108, ptr %"control value 26.44", align 1
  %109 = load ptr, ptr %"control value 26.44", align 1
  %110 = getelementptr i8, ptr %109, i32 2048
  store ptr %110, ptr %"control value 26.45", align 1
  %111 = load ptr, ptr %"control value 26.45", align 1
  %112 = load i32, ptr %111, align 1
  store i32 %112, ptr %"control value 26.46", align 1
  %113 = load i32, ptr %"control value 26.46", align 1
  %114 = sub i32 %113, 1
  store i32 %114, ptr %"control value 26.47", align 1
  %115 = load ptr, ptr %"control value 26.45", align 1
  %116 = load i32, ptr %"control value 26.47", align 1
  store i32 %116, ptr %115, align 1
  br label %if.end15

if.else14:                                        ; preds = %if.end12
  br label %if.end15

if.end15:                                         ; preds = %if.else14, %if.body13
  store i8 48, ptr %"control value 26.48", align 1
  %117 = load i64, ptr %carry, align 1
  store i64 %117, ptr %"control value 26.49", align 1
  %118 = load i64, ptr %"control value 26.49", align 1
  %119 = icmp ule i64 %118, 255
  %120 = and i1 true, %119
  br i1 %120, label %valid16, label %error17

valid16:                                          ; preds = %if.end15
  %121 = trunc i64 %118 to i8
  store i8 %121, ptr %"control value 26.50", align 1
  %122 = load i8, ptr %"control value 26.48", align 1
  %123 = load i8, ptr %"control value 26.50", align 1
  %124 = add i8 %122, %123
  store i8 %124, ptr %"control value 26.51", align 1
  %125 = load i8, ptr %"control value 26.51", align 1
  ret i8 %125

error17:                                          ; preds = %if.end15
  call void @tower_trap(ptr @60, i32 37575)
  unreachable
}

define internal i32 @tower.fn.float_text_digits(ptr %0, ptr %1, i32 %2, i32 %3, i8 zeroext %4) {
entry:
  %output = alloca ptr, align 4
  %digits = alloca ptr, align 4
  %length = alloca i32, align 4
  %exponent = alloca i32, align 4
  %negative = alloca i8, align 1
  %end = alloca i32, align 4
  %i = alloca i32, align 4
  %"control check 29.0" = alloca i8, align 1
  %start = alloca i32, align 4
  %i1 = alloca i32, align 4
  %j = alloca i32, align 4
  %"control check 29.1" = alloca i8, align 1
  %byte = alloca i8, align 1
  %"control value 29.0" = alloca i8, align 1
  %"control value 29.1" = alloca ptr, align 4
  %"control value 29.2" = alloca ptr, align 4
  %"control value 29.3" = alloca i32, align 4
  %"control value 29.4" = alloca i32, align 4
  %"control value 29.5" = alloca ptr, align 4
  %"control value 29.6" = alloca i8, align 1
  %"control value 29.7" = alloca ptr, align 4
  %"control value 29.8" = alloca ptr, align 4
  %"control value 29.9" = alloca i32, align 4
  %"control value 29.10" = alloca i32, align 4
  %"control value 29.11" = alloca ptr, align 4
  %"control value 29.12" = alloca ptr, align 4
  %"control value 29.13" = alloca i8, align 1
  %"control value 29.14" = alloca ptr, align 4
  %"control value 29.15" = alloca ptr, align 4
  %"control value 29.16" = alloca i32, align 4
  %"control value 29.17" = alloca i32, align 4
  %"control value 29.18" = alloca ptr, align 4
  %"control value 29.19" = alloca i8, align 1
  %"control value 29.20" = alloca i32, align 4
  %"control value 29.21" = alloca i8, align 1
  %"control value 29.22" = alloca ptr, align 4
  %"control value 29.23" = alloca ptr, align 4
  %"control value 29.24" = alloca i32, align 4
  %"control value 29.25" = alloca i32, align 4
  %"control value 29.26" = alloca ptr, align 4
  %"control value 29.27" = alloca i8, align 1
  %"control value 29.28" = alloca i32, align 4
  %"control value 29.29" = alloca i32, align 4
  %"control value 29.30" = alloca i8, align 1
  %"control value 29.31" = alloca i8, align 1
  %"control value 29.32" = alloca ptr, align 4
  %"control value 29.33" = alloca ptr, align 4
  %"control value 29.34" = alloca i32, align 4
  %"control value 29.35" = alloca i32, align 4
  %"control value 29.36" = alloca ptr, align 4
  %"control value 29.37" = alloca ptr, align 4
  %"control value 29.38" = alloca i32, align 4
  %"control value 29.39" = alloca i8, align 1
  %"control value 29.40" = alloca ptr, align 4
  %"control value 29.41" = alloca i32, align 4
  %"control value 29.42" = alloca i32, align 4
  %"control value 29.43" = alloca i32, align 4
  %"control value 29.44" = alloca i8, align 1
  %"control value 29.45" = alloca ptr, align 4
  %"control value 29.46" = alloca ptr, align 4
  %"control value 29.47" = alloca i32, align 4
  %"control value 29.48" = alloca i32, align 4
  %"control value 29.49" = alloca ptr, align 4
  %"control value 29.50" = alloca i8, align 1
  %"control value 29.51" = alloca i32, align 4
  %"control value 29.52" = alloca i8, align 1
  %"control value 29.53" = alloca ptr, align 4
  %"control value 29.54" = alloca ptr, align 4
  %"control value 29.55" = alloca i32, align 4
  %"control value 29.56" = alloca i32, align 4
  %"control value 29.57" = alloca ptr, align 4
  %"control value 29.58" = alloca i8, align 1
  %"control value 29.59" = alloca ptr, align 4
  %"control value 29.60" = alloca i32, align 4
  %"control value 29.61" = alloca i32, align 4
  %"control value 29.62" = alloca i32, align 4
  %"control value 29.63" = alloca ptr, align 4
  %"control value 29.64" = alloca ptr, align 4
  %"control value 29.65" = alloca i32, align 4
  %"control value 29.66" = alloca i32, align 4
  %"control value 29.67" = alloca ptr, align 4
  %"control value 29.68" = alloca i8, align 1
  %"control value 29.69" = alloca i32, align 4
  %"control value 29.70" = alloca i32, align 4
  %"control value 29.71" = alloca i32, align 4
  %"control value 29.72" = alloca i32, align 4
  %"control value 29.73" = alloca i8, align 1
  %"control value 29.74" = alloca i8, align 1
  %"control value 29.75" = alloca ptr, align 4
  %"control value 29.76" = alloca i32, align 4
  %"control value 29.77" = alloca i32, align 4
  %"control value 29.78" = alloca i32, align 4
  %"control value 29.79" = alloca i32, align 4
  %"control value 29.80" = alloca i32, align 4
  %"control value 29.81" = alloca i8, align 1
  %"control value 29.82" = alloca i32, align 4
  %"control value 29.83" = alloca i32, align 4
  %"control value 29.84" = alloca i32, align 4
  %"control value 29.85" = alloca i32, align 4
  %"control value 29.86" = alloca i32, align 4
  %"control value 29.87" = alloca i8, align 1
  %"control value 29.88" = alloca i8, align 1
  %"control value 29.89" = alloca ptr, align 4
  %"control value 29.90" = alloca i32, align 4
  %"control value 29.91" = alloca i8, align 1
  %"control value 29.92" = alloca ptr, align 4
  %"control value 29.93" = alloca ptr, align 4
  %"control value 29.94" = alloca i32, align 4
  %"control value 29.95" = alloca i32, align 4
  %"control value 29.96" = alloca ptr, align 4
  %"control value 29.97" = alloca ptr, align 4
  %"control value 29.98" = alloca i32, align 4
  %"control value 29.99" = alloca i8, align 1
  %"control value 29.100" = alloca ptr, align 4
  %"control value 29.101" = alloca ptr, align 4
  %"control value 29.102" = alloca i32, align 4
  %"control value 29.103" = alloca i32, align 4
  %"control value 29.104" = alloca ptr, align 4
  %"control value 29.105" = alloca i8, align 1
  %"control value 29.106" = alloca ptr, align 4
  %"control value 29.107" = alloca i32, align 4
  %"control value 29.108" = alloca ptr, align 4
  %"control value 29.109" = alloca i32, align 4
  store ptr %0, ptr %output, align 1
  store ptr %1, ptr %digits, align 1
  store i32 %2, ptr %length, align 1
  store i32 %3, ptr %exponent, align 1
  store i8 %4, ptr %negative, align 1
  store i32 0, ptr %end, align 1
  %5 = load i8, ptr %negative, align 1
  store i8 %5, ptr %"control value 29.0", align 1
  %6 = load i8, ptr %"control value 29.0", align 1
  %7 = icmp ne i8 %6, 0
  br i1 %7, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %8 = load ptr, ptr %output, align 1
  store ptr %8, ptr %"control value 29.1", align 1
  store ptr %end, ptr %"control value 29.2", align 1
  %9 = load ptr, ptr %"control value 29.2", align 1
  %10 = load i32, ptr %9, align 1
  store i32 %10, ptr %"control value 29.3", align 1
  %11 = load i32, ptr %"control value 29.3", align 1
  %12 = add i32 %11, 1
  store i32 %12, ptr %"control value 29.4", align 1
  %13 = load ptr, ptr %"control value 29.2", align 1
  %14 = load i32, ptr %"control value 29.4", align 1
  store i32 %14, ptr %13, align 1
  %15 = load ptr, ptr %"control value 29.1", align 1
  %16 = load i32, ptr %"control value 29.3", align 1
  %17 = mul i32 %16, 1
  %18 = getelementptr i8, ptr %15, i32 %17
  store ptr %18, ptr %"control value 29.5", align 1
  store i8 45, ptr %"control value 29.6", align 1
  %19 = load ptr, ptr %"control value 29.5", align 1
  %20 = load i8, ptr %"control value 29.6", align 1
  store i8 %20, ptr %19, align 1
  br label %if.end

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %21 = load ptr, ptr %output, align 1
  store ptr %21, ptr %"control value 29.7", align 1
  store ptr %end, ptr %"control value 29.8", align 1
  %22 = load ptr, ptr %"control value 29.8", align 1
  %23 = load i32, ptr %22, align 1
  store i32 %23, ptr %"control value 29.9", align 1
  %24 = load i32, ptr %"control value 29.9", align 1
  %25 = add i32 %24, 1
  store i32 %25, ptr %"control value 29.10", align 1
  %26 = load ptr, ptr %"control value 29.8", align 1
  %27 = load i32, ptr %"control value 29.10", align 1
  store i32 %27, ptr %26, align 1
  %28 = load ptr, ptr %"control value 29.7", align 1
  %29 = load i32, ptr %"control value 29.9", align 1
  %30 = mul i32 %29, 1
  %31 = getelementptr i8, ptr %28, i32 %30
  store ptr %31, ptr %"control value 29.11", align 1
  %32 = load ptr, ptr %digits, align 1
  store ptr %32, ptr %"control value 29.12", align 1
  %33 = load ptr, ptr %"control value 29.12", align 1
  %34 = getelementptr i8, ptr %33, i32 0
  %35 = load i8, ptr %34, align 1
  store i8 %35, ptr %"control value 29.13", align 1
  %36 = load ptr, ptr %"control value 29.11", align 1
  %37 = load i8, ptr %"control value 29.13", align 1
  store i8 %37, ptr %36, align 1
  %38 = load ptr, ptr %output, align 1
  store ptr %38, ptr %"control value 29.14", align 1
  store ptr %end, ptr %"control value 29.15", align 1
  %39 = load ptr, ptr %"control value 29.15", align 1
  %40 = load i32, ptr %39, align 1
  store i32 %40, ptr %"control value 29.16", align 1
  %41 = load i32, ptr %"control value 29.16", align 1
  %42 = add i32 %41, 1
  store i32 %42, ptr %"control value 29.17", align 1
  %43 = load ptr, ptr %"control value 29.15", align 1
  %44 = load i32, ptr %"control value 29.17", align 1
  store i32 %44, ptr %43, align 1
  %45 = load ptr, ptr %"control value 29.14", align 1
  %46 = load i32, ptr %"control value 29.16", align 1
  %47 = mul i32 %46, 1
  %48 = getelementptr i8, ptr %45, i32 %47
  store ptr %48, ptr %"control value 29.18", align 1
  store i8 46, ptr %"control value 29.19", align 1
  %49 = load ptr, ptr %"control value 29.18", align 1
  %50 = load i8, ptr %"control value 29.19", align 1
  store i8 %50, ptr %49, align 1
  %51 = load i32, ptr %length, align 1
  store i32 %51, ptr %"control value 29.20", align 1
  %52 = load i32, ptr %"control value 29.20", align 1
  %53 = icmp eq i32 %52, 1
  %54 = zext i1 %53 to i8
  store i8 %54, ptr %"control value 29.21", align 1
  %55 = load i8, ptr %"control value 29.21", align 1
  %56 = icmp ne i8 %55, 0
  br i1 %56, label %if.body2, label %if.else3

if.body2:                                         ; preds = %if.end
  %57 = load ptr, ptr %output, align 1
  store ptr %57, ptr %"control value 29.22", align 1
  store ptr %end, ptr %"control value 29.23", align 1
  %58 = load ptr, ptr %"control value 29.23", align 1
  %59 = load i32, ptr %58, align 1
  store i32 %59, ptr %"control value 29.24", align 1
  %60 = load i32, ptr %"control value 29.24", align 1
  %61 = add i32 %60, 1
  store i32 %61, ptr %"control value 29.25", align 1
  %62 = load ptr, ptr %"control value 29.23", align 1
  %63 = load i32, ptr %"control value 29.25", align 1
  store i32 %63, ptr %62, align 1
  %64 = load ptr, ptr %"control value 29.22", align 1
  %65 = load i32, ptr %"control value 29.24", align 1
  %66 = mul i32 %65, 1
  %67 = getelementptr i8, ptr %64, i32 %66
  store ptr %67, ptr %"control value 29.26", align 1
  store i8 48, ptr %"control value 29.27", align 1
  %68 = load ptr, ptr %"control value 29.26", align 1
  %69 = load i8, ptr %"control value 29.27", align 1
  store i8 %69, ptr %68, align 1
  br label %if.end4

if.else3:                                         ; preds = %if.end
  br label %if.end4

if.end4:                                          ; preds = %if.else3, %if.body2
  store i32 1, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end7, %if.end4
  %70 = load i32, ptr %i, align 1
  store i32 %70, ptr %"control value 29.28", align 1
  %71 = load i32, ptr %length, align 1
  store i32 %71, ptr %"control value 29.29", align 1
  %72 = load i32, ptr %"control value 29.28", align 1
  %73 = load i32, ptr %"control value 29.29", align 1
  %74 = icmp ult i32 %72, %73
  %75 = zext i1 %74 to i8
  store i8 %75, ptr %"control value 29.30", align 1
  %76 = load i8, ptr %"control value 29.30", align 1
  store i8 %76, ptr %"control check 29.0", align 1
  %77 = load i8, ptr %"control check 29.0", align 1
  store i8 %77, ptr %"control value 29.31", align 1
  %78 = load i8, ptr %"control value 29.31", align 1
  %79 = icmp ne i8 %78, 0
  br i1 %79, label %if.body5, label %if.else6

loop.end:                                         ; preds = %if.else6
  %80 = load i32, ptr %exponent, align 1
  store i32 %80, ptr %"control value 29.43", align 1
  %81 = load i32, ptr %"control value 29.43", align 1
  %82 = icmp ne i32 %81, 0
  %83 = zext i1 %82 to i8
  store i8 %83, ptr %"control value 29.44", align 1
  %84 = load i8, ptr %"control value 29.44", align 1
  %85 = icmp ne i8 %84, 0
  br i1 %85, label %if.body8, label %if.else9

if.body5:                                         ; preds = %loop
  %86 = load ptr, ptr %output, align 1
  store ptr %86, ptr %"control value 29.32", align 1
  store ptr %end, ptr %"control value 29.33", align 1
  %87 = load ptr, ptr %"control value 29.33", align 1
  %88 = load i32, ptr %87, align 1
  store i32 %88, ptr %"control value 29.34", align 1
  %89 = load i32, ptr %"control value 29.34", align 1
  %90 = add i32 %89, 1
  store i32 %90, ptr %"control value 29.35", align 1
  %91 = load ptr, ptr %"control value 29.33", align 1
  %92 = load i32, ptr %"control value 29.35", align 1
  store i32 %92, ptr %91, align 1
  %93 = load ptr, ptr %"control value 29.32", align 1
  %94 = load i32, ptr %"control value 29.34", align 1
  %95 = mul i32 %94, 1
  %96 = getelementptr i8, ptr %93, i32 %95
  store ptr %96, ptr %"control value 29.36", align 1
  %97 = load ptr, ptr %digits, align 1
  store ptr %97, ptr %"control value 29.37", align 1
  %98 = load i32, ptr %i, align 1
  store i32 %98, ptr %"control value 29.38", align 1
  %99 = load ptr, ptr %"control value 29.37", align 1
  %100 = load i32, ptr %"control value 29.38", align 1
  %101 = mul i32 %100, 1
  %102 = getelementptr i8, ptr %99, i32 %101
  %103 = load i8, ptr %102, align 1
  store i8 %103, ptr %"control value 29.39", align 1
  %104 = load ptr, ptr %"control value 29.36", align 1
  %105 = load i8, ptr %"control value 29.39", align 1
  store i8 %105, ptr %104, align 1
  br label %if.end7

if.else6:                                         ; preds = %loop
  br label %loop.end

if.end7:                                          ; preds = %if.body5
  store ptr %i, ptr %"control value 29.40", align 1
  %106 = load ptr, ptr %"control value 29.40", align 1
  %107 = load i32, ptr %106, align 1
  store i32 %107, ptr %"control value 29.41", align 1
  %108 = load i32, ptr %"control value 29.41", align 1
  %109 = add i32 %108, 1
  store i32 %109, ptr %"control value 29.42", align 1
  %110 = load ptr, ptr %"control value 29.40", align 1
  %111 = load i32, ptr %"control value 29.42", align 1
  store i32 %111, ptr %110, align 1
  br label %loop

if.body8:                                         ; preds = %loop.end
  %112 = load ptr, ptr %output, align 1
  store ptr %112, ptr %"control value 29.45", align 1
  store ptr %end, ptr %"control value 29.46", align 1
  %113 = load ptr, ptr %"control value 29.46", align 1
  %114 = load i32, ptr %113, align 1
  store i32 %114, ptr %"control value 29.47", align 1
  %115 = load i32, ptr %"control value 29.47", align 1
  %116 = add i32 %115, 1
  store i32 %116, ptr %"control value 29.48", align 1
  %117 = load ptr, ptr %"control value 29.46", align 1
  %118 = load i32, ptr %"control value 29.48", align 1
  store i32 %118, ptr %117, align 1
  %119 = load ptr, ptr %"control value 29.45", align 1
  %120 = load i32, ptr %"control value 29.47", align 1
  %121 = mul i32 %120, 1
  %122 = getelementptr i8, ptr %119, i32 %121
  store ptr %122, ptr %"control value 29.49", align 1
  store i8 101, ptr %"control value 29.50", align 1
  %123 = load ptr, ptr %"control value 29.49", align 1
  %124 = load i8, ptr %"control value 29.50", align 1
  store i8 %124, ptr %123, align 1
  %125 = load i32, ptr %exponent, align 1
  store i32 %125, ptr %"control value 29.51", align 1
  %126 = load i32, ptr %"control value 29.51", align 1
  %127 = icmp slt i32 %126, 0
  %128 = zext i1 %127 to i8
  store i8 %128, ptr %"control value 29.52", align 1
  %129 = load i8, ptr %"control value 29.52", align 1
  %130 = icmp ne i8 %129, 0
  br i1 %130, label %if.body11, label %if.else12

if.else9:                                         ; preds = %loop.end
  br label %if.end10

if.end10:                                         ; preds = %loop.end32, %if.else9
  %131 = load ptr, ptr %output, align 1
  store ptr %131, ptr %"control value 29.106", align 1
  %132 = load i32, ptr %end, align 1
  store i32 %132, ptr %"control value 29.107", align 1
  %133 = load ptr, ptr %"control value 29.106", align 1
  %134 = load i32, ptr %"control value 29.107", align 1
  %135 = mul i32 %134, 1
  %136 = getelementptr i8, ptr %133, i32 %135
  store ptr %136, ptr %"control value 29.108", align 1
  %137 = load ptr, ptr %"control value 29.108", align 1
  store i8 0, ptr %137, align 1
  %138 = load i32, ptr %end, align 1
  store i32 %138, ptr %"control value 29.109", align 1
  %139 = load i32, ptr %"control value 29.109", align 1
  ret i32 %139

if.body11:                                        ; preds = %if.body8
  %140 = load ptr, ptr %output, align 1
  store ptr %140, ptr %"control value 29.53", align 1
  store ptr %end, ptr %"control value 29.54", align 1
  %141 = load ptr, ptr %"control value 29.54", align 1
  %142 = load i32, ptr %141, align 1
  store i32 %142, ptr %"control value 29.55", align 1
  %143 = load i32, ptr %"control value 29.55", align 1
  %144 = add i32 %143, 1
  store i32 %144, ptr %"control value 29.56", align 1
  %145 = load ptr, ptr %"control value 29.54", align 1
  %146 = load i32, ptr %"control value 29.56", align 1
  store i32 %146, ptr %145, align 1
  %147 = load ptr, ptr %"control value 29.53", align 1
  %148 = load i32, ptr %"control value 29.55", align 1
  %149 = mul i32 %148, 1
  %150 = getelementptr i8, ptr %147, i32 %149
  store ptr %150, ptr %"control value 29.57", align 1
  store i8 45, ptr %"control value 29.58", align 1
  %151 = load ptr, ptr %"control value 29.57", align 1
  %152 = load i8, ptr %"control value 29.58", align 1
  store i8 %152, ptr %151, align 1
  store ptr %exponent, ptr %"control value 29.59", align 1
  %153 = load i32, ptr %exponent, align 1
  store i32 %153, ptr %"control value 29.60", align 1
  %154 = load i32, ptr %"control value 29.60", align 1
  %155 = sub i32 0, %154
  store i32 %155, ptr %"control value 29.61", align 1
  %156 = load ptr, ptr %"control value 29.59", align 1
  %157 = load i32, ptr %"control value 29.61", align 1
  store i32 %157, ptr %156, align 1
  br label %if.end13

if.else12:                                        ; preds = %if.body8
  br label %if.end13

if.end13:                                         ; preds = %if.else12, %if.body11
  %158 = load i32, ptr %end, align 1
  store i32 %158, ptr %"control value 29.62", align 1
  %159 = load i32, ptr %"control value 29.62", align 1
  store i32 %159, ptr %start, align 1
  br label %loop14

loop14:                                           ; preds = %if.end30, %if.end13
  %160 = load ptr, ptr %output, align 1
  store ptr %160, ptr %"control value 29.63", align 1
  store ptr %end, ptr %"control value 29.64", align 1
  %161 = load ptr, ptr %"control value 29.64", align 1
  %162 = load i32, ptr %161, align 1
  store i32 %162, ptr %"control value 29.65", align 1
  %163 = load i32, ptr %"control value 29.65", align 1
  %164 = add i32 %163, 1
  store i32 %164, ptr %"control value 29.66", align 1
  %165 = load ptr, ptr %"control value 29.64", align 1
  %166 = load i32, ptr %"control value 29.66", align 1
  store i32 %166, ptr %165, align 1
  %167 = load ptr, ptr %"control value 29.63", align 1
  %168 = load i32, ptr %"control value 29.65", align 1
  %169 = mul i32 %168, 1
  %170 = getelementptr i8, ptr %167, i32 %169
  store ptr %170, ptr %"control value 29.67", align 1
  store i8 48, ptr %"control value 29.68", align 1
  %171 = load i32, ptr %exponent, align 1
  store i32 %171, ptr %"control value 29.69", align 1
  store i32 10, ptr %"control value 29.70", align 1
  %172 = load i32, ptr %"control value 29.70", align 1
  %173 = zext i32 %172 to i64
  %174 = icmp ule i64 %173, 2147483647
  %175 = and i1 true, %174
  br i1 %175, label %valid, label %error

loop.end15:                                       ; preds = %if.body28
  %176 = load i32, ptr %start, align 1
  store i32 %176, ptr %"control value 29.82", align 1
  %177 = load i32, ptr %"control value 29.82", align 1
  store i32 %177, ptr %i1, align 1
  %178 = load i32, ptr %end, align 1
  store i32 %178, ptr %"control value 29.83", align 1
  %179 = load i32, ptr %"control value 29.83", align 1
  %180 = sub i32 %179, 1
  store i32 %180, ptr %"control value 29.84", align 1
  %181 = load i32, ptr %"control value 29.84", align 1
  store i32 %181, ptr %j, align 1
  br label %loop31

valid:                                            ; preds = %loop14
  store i32 %172, ptr %"control value 29.71", align 1
  %182 = load i32, ptr %"control value 29.69", align 1
  %183 = load i32, ptr %"control value 29.71", align 1
  %184 = icmp ne i32 %183, 0
  br i1 %184, label %valid16, label %error17

error:                                            ; preds = %loop14
  call void @tower_trap(ptr @61, i32 42589)
  unreachable

valid16:                                          ; preds = %valid
  %185 = icmp eq i32 %182, -2147483648
  %186 = icmp eq i32 %183, -1
  %187 = and i1 %185, %186
  %188 = xor i1 %187, true
  br i1 %188, label %valid18, label %error19

error17:                                          ; preds = %valid
  call void @tower_trap(ptr @62, i32 42589)
  unreachable

valid18:                                          ; preds = %valid16
  %189 = srem i32 %182, %183
  store i32 %189, ptr %"control value 29.72", align 1
  %190 = load i32, ptr %"control value 29.72", align 1
  %191 = sext i32 %190 to i64
  %192 = icmp sge i64 %191, 0
  %193 = icmp ule i64 %191, 255
  %194 = and i1 %192, %193
  br i1 %194, label %valid20, label %error21

error19:                                          ; preds = %valid16
  call void @tower_trap(ptr @63, i32 42589)
  unreachable

valid20:                                          ; preds = %valid18
  %195 = trunc i32 %190 to i8
  store i8 %195, ptr %"control value 29.73", align 1
  %196 = load i8, ptr %"control value 29.68", align 1
  %197 = load i8, ptr %"control value 29.73", align 1
  %198 = add i8 %196, %197
  store i8 %198, ptr %"control value 29.74", align 1
  %199 = load ptr, ptr %"control value 29.67", align 1
  %200 = load i8, ptr %"control value 29.74", align 1
  store i8 %200, ptr %199, align 1
  store ptr %exponent, ptr %"control value 29.75", align 1
  %201 = load ptr, ptr %"control value 29.75", align 1
  %202 = load i32, ptr %201, align 1
  store i32 %202, ptr %"control value 29.76", align 1
  store i32 10, ptr %"control value 29.77", align 1
  %203 = load i32, ptr %"control value 29.77", align 1
  %204 = zext i32 %203 to i64
  %205 = icmp ule i64 %204, 2147483647
  %206 = and i1 true, %205
  br i1 %206, label %valid22, label %error23

error21:                                          ; preds = %valid18
  call void @tower_trap(ptr @64, i32 42589)
  unreachable

valid22:                                          ; preds = %valid20
  store i32 %203, ptr %"control value 29.78", align 1
  %207 = load i32, ptr %"control value 29.76", align 1
  %208 = load i32, ptr %"control value 29.78", align 1
  %209 = icmp ne i32 %208, 0
  br i1 %209, label %valid24, label %error25

error23:                                          ; preds = %valid20
  call void @tower_trap(ptr @65, i32 42589)
  unreachable

valid24:                                          ; preds = %valid22
  %210 = icmp eq i32 %207, -2147483648
  %211 = icmp eq i32 %208, -1
  %212 = and i1 %210, %211
  %213 = xor i1 %212, true
  br i1 %213, label %valid26, label %error27

error25:                                          ; preds = %valid22
  call void @tower_trap(ptr @66, i32 42589)
  unreachable

valid26:                                          ; preds = %valid24
  %214 = sdiv i32 %207, %208
  store i32 %214, ptr %"control value 29.79", align 1
  %215 = load ptr, ptr %"control value 29.75", align 1
  %216 = load i32, ptr %"control value 29.79", align 1
  store i32 %216, ptr %215, align 1
  %217 = load i32, ptr %exponent, align 1
  store i32 %217, ptr %"control value 29.80", align 1
  %218 = load i32, ptr %"control value 29.80", align 1
  %219 = icmp eq i32 %218, 0
  %220 = zext i1 %219 to i8
  store i8 %220, ptr %"control value 29.81", align 1
  %221 = load i8, ptr %"control value 29.81", align 1
  %222 = icmp ne i8 %221, 0
  br i1 %222, label %if.body28, label %if.else29

error27:                                          ; preds = %valid24
  call void @tower_trap(ptr @67, i32 42589)
  unreachable

if.body28:                                        ; preds = %valid26
  br label %loop.end15

if.else29:                                        ; preds = %valid26
  br label %if.end30

if.end30:                                         ; preds = %if.else29
  br label %loop14

loop31:                                           ; preds = %if.end35, %loop.end15
  %223 = load i32, ptr %i1, align 1
  store i32 %223, ptr %"control value 29.85", align 1
  %224 = load i32, ptr %j, align 1
  store i32 %224, ptr %"control value 29.86", align 1
  %225 = load i32, ptr %"control value 29.85", align 1
  %226 = load i32, ptr %"control value 29.86", align 1
  %227 = icmp ult i32 %225, %226
  %228 = zext i1 %227 to i8
  store i8 %228, ptr %"control value 29.87", align 1
  %229 = load i8, ptr %"control value 29.87", align 1
  store i8 %229, ptr %"control check 29.1", align 1
  %230 = load i8, ptr %"control check 29.1", align 1
  store i8 %230, ptr %"control value 29.88", align 1
  %231 = load i8, ptr %"control value 29.88", align 1
  %232 = icmp ne i8 %231, 0
  br i1 %232, label %if.body33, label %if.else34

loop.end32:                                       ; preds = %if.else34
  br label %if.end10

if.body33:                                        ; preds = %loop31
  %233 = load ptr, ptr %output, align 1
  store ptr %233, ptr %"control value 29.89", align 1
  %234 = load i32, ptr %i1, align 1
  store i32 %234, ptr %"control value 29.90", align 1
  %235 = load ptr, ptr %"control value 29.89", align 1
  %236 = load i32, ptr %"control value 29.90", align 1
  %237 = mul i32 %236, 1
  %238 = getelementptr i8, ptr %235, i32 %237
  %239 = load i8, ptr %238, align 1
  store i8 %239, ptr %"control value 29.91", align 1
  %240 = load i8, ptr %"control value 29.91", align 1
  store i8 %240, ptr %byte, align 1
  %241 = load ptr, ptr %output, align 1
  store ptr %241, ptr %"control value 29.92", align 1
  store ptr %i1, ptr %"control value 29.93", align 1
  %242 = load ptr, ptr %"control value 29.93", align 1
  %243 = load i32, ptr %242, align 1
  store i32 %243, ptr %"control value 29.94", align 1
  %244 = load i32, ptr %"control value 29.94", align 1
  %245 = add i32 %244, 1
  store i32 %245, ptr %"control value 29.95", align 1
  %246 = load ptr, ptr %"control value 29.93", align 1
  %247 = load i32, ptr %"control value 29.95", align 1
  store i32 %247, ptr %246, align 1
  %248 = load ptr, ptr %"control value 29.92", align 1
  %249 = load i32, ptr %"control value 29.94", align 1
  %250 = mul i32 %249, 1
  %251 = getelementptr i8, ptr %248, i32 %250
  store ptr %251, ptr %"control value 29.96", align 1
  %252 = load ptr, ptr %output, align 1
  store ptr %252, ptr %"control value 29.97", align 1
  %253 = load i32, ptr %j, align 1
  store i32 %253, ptr %"control value 29.98", align 1
  %254 = load ptr, ptr %"control value 29.97", align 1
  %255 = load i32, ptr %"control value 29.98", align 1
  %256 = mul i32 %255, 1
  %257 = getelementptr i8, ptr %254, i32 %256
  %258 = load i8, ptr %257, align 1
  store i8 %258, ptr %"control value 29.99", align 1
  %259 = load ptr, ptr %"control value 29.96", align 1
  %260 = load i8, ptr %"control value 29.99", align 1
  store i8 %260, ptr %259, align 1
  %261 = load ptr, ptr %output, align 1
  store ptr %261, ptr %"control value 29.100", align 1
  store ptr %j, ptr %"control value 29.101", align 1
  %262 = load ptr, ptr %"control value 29.101", align 1
  %263 = load i32, ptr %262, align 1
  store i32 %263, ptr %"control value 29.102", align 1
  %264 = load i32, ptr %"control value 29.102", align 1
  %265 = sub i32 %264, 1
  store i32 %265, ptr %"control value 29.103", align 1
  %266 = load ptr, ptr %"control value 29.101", align 1
  %267 = load i32, ptr %"control value 29.103", align 1
  store i32 %267, ptr %266, align 1
  %268 = load ptr, ptr %"control value 29.100", align 1
  %269 = load i32, ptr %"control value 29.102", align 1
  %270 = mul i32 %269, 1
  %271 = getelementptr i8, ptr %268, i32 %270
  store ptr %271, ptr %"control value 29.104", align 1
  %272 = load i8, ptr %byte, align 1
  store i8 %272, ptr %"control value 29.105", align 1
  %273 = load ptr, ptr %"control value 29.104", align 1
  %274 = load i8, ptr %"control value 29.105", align 1
  store i8 %274, ptr %273, align 1
  br label %if.end35

if.else34:                                        ; preds = %loop31
  br label %loop.end32

if.end35:                                         ; preds = %if.body33
  br label %loop31
}

define internal i32 @tower.fn.float_text(i64 %0, i32 %1, ptr %2) {
entry:
  %raw = alloca i64, align 8
  %width = alloca i32, align 4
  %output = alloca ptr, align 4
  %layout = alloca [24 x i8], align 8
  %value = alloca [24 x i8], align 8
  %text = alloca ptr, align 4
  %end = alloca i32, align 4
  %"control check 30.0" = alloca i8, align 1
  %number = alloca [2052 x i8], align 4
  %binary_power = alloca i32, align 4
  %scale = alloca i32, align 4
  %i = alloca i32, align 4
  %"control check 30.1" = alloca i8, align 1
  %exact = alloca [1200 x i8], align 1
  %count = alloca i32, align 4
  %exponent = alloca i32, align 4
  %limit = alloca i32, align 4
  %length = alloca i32, align 4
  %digits = alloca [32 x i8], align 1
  %i1 = alloca i32, align 4
  %"control check 30.2" = alloca i8, align 1
  %last = alloca i32, align 4
  %up = alloca i8, align 1
  %i2 = alloca i32, align 4
  %"control check 30.3" = alloca i8, align 1
  %i3 = alloca i32, align 4
  %"control check 30.4" = alloca i8, align 1
  %"control check 30.5" = alloca i8, align 1
  %"control value 30.0" = alloca ptr, align 4
  %"control value 30.1" = alloca [24 x i8], align 8
  %"control value 30.2" = alloca i32, align 4
  %"control value 30.3" = alloca ptr, align 4
  %"control value 30.4" = alloca ptr, align 4
  %"control value 30.5" = alloca ptr, align 4
  %"control value 30.6" = alloca ptr, align 4
  %"control value 30.7" = alloca ptr, align 4
  %"control value 30.8" = alloca ptr, align 4
  %"control value 30.9" = alloca ptr, align 4
  %"control value 30.10" = alloca i32, align 4
  %"control value 30.11" = alloca ptr, align 4
  %"control value 30.12" = alloca ptr, align 4
  %"control value 30.13" = alloca ptr, align 4
  %"control value 30.14" = alloca ptr, align 4
  %"control value 30.15" = alloca i32, align 4
  %"control value 30.16" = alloca ptr, align 4
  %"control value 30.17" = alloca ptr, align 4
  %"control value 30.18" = alloca ptr, align 4
  %"control value 30.19" = alloca ptr, align 4
  %"control value 30.20" = alloca i64, align 8
  %"control value 30.21" = alloca ptr, align 4
  %"control value 30.22" = alloca ptr, align 4
  %"control value 30.23" = alloca ptr, align 4
  %"control value 30.24" = alloca ptr, align 4
  %"control value 30.25" = alloca i64, align 8
  %"control value 30.26" = alloca ptr, align 4
  %"control value 30.27" = alloca [24 x i8], align 8
  %"control value 30.28" = alloca i64, align 8
  %"control value 30.29" = alloca [24 x i8], align 8
  %"control value 30.30" = alloca ptr, align 4
  %"control value 30.31" = alloca ptr, align 4
  %"control value 30.32" = alloca ptr, align 4
  %"control value 30.33" = alloca ptr, align 4
  %"control value 30.34" = alloca ptr, align 4
  %"control value 30.35" = alloca ptr, align 4
  %"control value 30.36" = alloca i32, align 4
  %"control value 30.37" = alloca ptr, align 4
  %"control value 30.38" = alloca ptr, align 4
  %"control value 30.39" = alloca ptr, align 4
  %"control value 30.40" = alloca ptr, align 4
  %"control value 30.41" = alloca i32, align 4
  %"control value 30.42" = alloca ptr, align 4
  %"control value 30.43" = alloca ptr, align 4
  %"control value 30.44" = alloca ptr, align 4
  %"control value 30.45" = alloca ptr, align 4
  %"control value 30.46" = alloca i64, align 8
  %"control value 30.47" = alloca ptr, align 4
  %"control value 30.48" = alloca ptr, align 4
  %"control value 30.49" = alloca ptr, align 4
  %"control value 30.50" = alloca ptr, align 4
  %"control value 30.51" = alloca i64, align 8
  %"control value 30.52" = alloca ptr, align 4
  %"control value 30.53" = alloca ptr, align 4
  %"control value 30.54" = alloca ptr, align 4
  %"control value 30.55" = alloca ptr, align 4
  %"control value 30.56" = alloca ptr, align 4
  %"control value 30.57" = alloca ptr, align 4
  %"control value 30.58" = alloca ptr, align 4
  %"control value 30.59" = alloca ptr, align 4
  %"control value 30.60" = alloca i8, align 1
  %"control value 30.61" = alloca ptr, align 4
  %"control value 30.62" = alloca ptr, align 4
  %"control value 30.63" = alloca ptr, align 4
  %"control value 30.64" = alloca ptr, align 4
  %"control value 30.65" = alloca i32, align 4
  %"control value 30.66" = alloca ptr, align 4
  %"control value 30.67" = alloca ptr, align 4
  %"control value 30.68" = alloca ptr, align 4
  %"control value 30.69" = alloca ptr, align 4
  %"control value 30.70" = alloca i64, align 8
  %"control value 30.71" = alloca ptr, align 4
  %"control value 30.72" = alloca ptr, align 4
  %"control value 30.73" = alloca ptr, align 4
  %"control value 30.74" = alloca ptr, align 4
  %"control value 30.75" = alloca i32, align 4
  %"control value 30.76" = alloca i32, align 4
  %"control value 30.77" = alloca i8, align 1
  %"control value 30.78" = alloca ptr, align 4
  %"control value 30.79" = alloca i8, align 1
  %"control value 30.80" = alloca i32, align 4
  %"control value 30.81" = alloca i32, align 4
  %"control value 30.82" = alloca i8, align 1
  %"control value 30.83" = alloca i8, align 1
  %"control value 30.84" = alloca i32, align 4
  %"control value 30.85" = alloca i8, align 1
  %"control value 30.86" = alloca i32, align 4
  %"control value 30.87" = alloca i8, align 1
  %"control value 30.88" = alloca ptr, align 4
  %"control value 30.89" = alloca i8, align 1
  %"control value 30.90" = alloca ptr, align 4
  %"control value 30.91" = alloca ptr, align 4
  %"control value 30.92" = alloca i32, align 4
  %"control value 30.93" = alloca i8, align 1
  %"control value 30.94" = alloca i8, align 1
  %"control value 30.95" = alloca i8, align 1
  %"control value 30.96" = alloca ptr, align 4
  %"control value 30.97" = alloca i32, align 4
  %"control value 30.98" = alloca ptr, align 4
  %"control value 30.99" = alloca ptr, align 4
  %"control value 30.100" = alloca i32, align 4
  %"control value 30.101" = alloca i8, align 1
  %"control value 30.102" = alloca ptr, align 4
  %"control value 30.103" = alloca i32, align 4
  %"control value 30.104" = alloca i32, align 4
  %"control value 30.105" = alloca ptr, align 4
  %"control value 30.106" = alloca i32, align 4
  %"control value 30.107" = alloca ptr, align 4
  %"control value 30.108" = alloca i32, align 4
  %"control value 30.109" = alloca ptr, align 4
  %"control value 30.110" = alloca i64, align 8
  %"control value 30.111" = alloca i32, align 4
  %"control value 30.112" = alloca i32, align 4
  %"control value 30.113" = alloca i32, align 4
  %"control value 30.114" = alloca i32, align 4
  %"control value 30.115" = alloca i32, align 4
  %"control value 30.116" = alloca i8, align 1
  %"control value 30.117" = alloca ptr, align 4
  %"control value 30.118" = alloca i32, align 4
  %"control value 30.119" = alloca i32, align 4
  %"control value 30.120" = alloca ptr, align 4
  %"control value 30.121" = alloca i32, align 4
  %"control value 30.122" = alloca i32, align 4
  %"control value 30.123" = alloca i32, align 4
  %"control value 30.124" = alloca i32, align 4
  %"control value 30.125" = alloca i8, align 1
  %"control value 30.126" = alloca i8, align 1
  %"control value 30.127" = alloca ptr, align 4
  %"control value 30.128" = alloca i32, align 4
  %"control value 30.129" = alloca ptr, align 4
  %"control value 30.130" = alloca i32, align 4
  %"control value 30.131" = alloca i32, align 4
  %"control value 30.132" = alloca ptr, align 4
  %"control value 30.133" = alloca i32, align 4
  %"control value 30.134" = alloca i32, align 4
  %"control value 30.135" = alloca ptr, align 4
  %"control value 30.136" = alloca ptr, align 4
  %"control value 30.137" = alloca i8, align 1
  %"control value 30.138" = alloca i32, align 4
  %"control value 30.139" = alloca i8, align 1
  %"control value 30.140" = alloca i32, align 4
  %"control value 30.141" = alloca i8, align 1
  %"control value 30.142" = alloca i32, align 4
  %"control value 30.143" = alloca i32, align 4
  %"control value 30.144" = alloca i32, align 4
  %"control value 30.145" = alloca i32, align 4
  %"control value 30.146" = alloca i32, align 4
  %"control value 30.147" = alloca i32, align 4
  %"control value 30.148" = alloca i32, align 4
  %"control value 30.149" = alloca i32, align 4
  %"control value 30.150" = alloca i8, align 1
  %"control value 30.151" = alloca i32, align 4
  %"control value 30.152" = alloca i32, align 4
  %"control value 30.153" = alloca i32, align 4
  %"control value 30.154" = alloca i32, align 4
  %"control value 30.155" = alloca i32, align 4
  %"control value 30.156" = alloca i8, align 1
  %"control value 30.157" = alloca i32, align 4
  %"control value 30.158" = alloca i32, align 4
  %"control value 30.159" = alloca i32, align 4
  %"control value 30.160" = alloca i32, align 4
  %"control value 30.161" = alloca i32, align 4
  %"control value 30.162" = alloca i8, align 1
  %"control value 30.163" = alloca i8, align 1
  %"control value 30.164" = alloca i32, align 4
  %"control value 30.165" = alloca ptr, align 4
  %"control value 30.166" = alloca i32, align 4
  %"control value 30.167" = alloca i32, align 4
  %"control value 30.168" = alloca i32, align 4
  %"control value 30.169" = alloca i32, align 4
  %"control value 30.170" = alloca i8, align 1
  %"control value 30.171" = alloca ptr, align 4
  %"control value 30.172" = alloca i32, align 4
  %"control value 30.173" = alloca i32, align 4
  %"control value 30.174" = alloca i32, align 4
  %"control value 30.175" = alloca i32, align 4
  %"control value 30.176" = alloca i8, align 1
  %"control value 30.177" = alloca i32, align 4
  %"control value 30.178" = alloca i32, align 4
  %"control value 30.179" = alloca i32, align 4
  %"control value 30.180" = alloca i32, align 4
  %"control value 30.186" = alloca i32, align 4
  %"control value 30.187" = alloca i8, align 1
  %"control value 30.188" = alloca i8, align 1
  %"control value 30.189" = alloca i8, align 1
  %"control value 30.190" = alloca i32, align 4
  %"control value 30.191" = alloca i8, align 1
  %"control value 30.192" = alloca i8, align 1
  %"control value 30.193" = alloca i8, align 1
  %"control value 30.194" = alloca ptr, align 4
  %"control value 30.195" = alloca i32, align 4
  %"control value 30.196" = alloca i32, align 4
  %"control value 30.197" = alloca i8, align 1
  %"control value 30.198" = alloca i8, align 1
  %"control value 30.199" = alloca i8, align 1
  %"control value 30.200" = alloca i32, align 4
  %"control value 30.201" = alloca i32, align 4
  %"control value 30.202" = alloca i8, align 1
  %"control value 30.203" = alloca i8, align 1
  %"control value 30.204" = alloca ptr, align 4
  %"control value 30.205" = alloca i8, align 1
  %"control value 30.206" = alloca i8, align 1
  %"control value 30.207" = alloca i8, align 1
  %"control value 30.208" = alloca i32, align 4
  %"control value 30.209" = alloca i8, align 1
  %"control value 30.210" = alloca i8, align 1
  %"control value 30.211" = alloca i8, align 1
  %"control value 30.212" = alloca ptr, align 4
  %"control value 30.213" = alloca i32, align 4
  %"control value 30.214" = alloca i32, align 4
  %"control value 30.215" = alloca i8, align 1
  %"control value 30.216" = alloca i32, align 4
  %"control value 30.217" = alloca i32, align 4
  %"control value 30.218" = alloca i8, align 1
  %"control value 30.219" = alloca i8, align 1
  %"control value 30.220" = alloca i32, align 4
  %"control value 30.221" = alloca i32, align 4
  %"control value 30.222" = alloca i8, align 1
  %"control value 30.223" = alloca i8, align 1
  %"control value 30.224" = alloca i8, align 1
  %"control value 30.225" = alloca i8, align 1
  %"control value 30.226" = alloca ptr, align 4
  %"control value 30.227" = alloca i32, align 4
  %"control value 30.228" = alloca i32, align 4
  %"control value 30.229" = alloca ptr, align 4
  %"control value 30.230" = alloca i8, align 1
  %"control value 30.231" = alloca i32, align 4
  %"control value 30.232" = alloca i8, align 1
  %"control value 30.233" = alloca ptr, align 4
  %"control value 30.234" = alloca i8, align 1
  %"control value 30.235" = alloca i8, align 1
  %"control value 30.236" = alloca ptr, align 4
  %"control value 30.237" = alloca i32, align 4
  %"control value 30.238" = alloca i32, align 4
  %"control value 30.239" = alloca i32, align 4
  %"control value 30.240" = alloca i32, align 4
  %"control value 30.241" = alloca ptr, align 4
  %"control value 30.242" = alloca i8, align 1
  %"control value 30.243" = alloca i8, align 1
  %"control value 30.244" = alloca i32, align 4
  %"control value 30.245" = alloca i8, align 1
  %"control value 30.246" = alloca i8, align 1
  %"control value 30.247" = alloca i32, align 4
  %"control value 30.248" = alloca i32, align 4
  %"control value 30.249" = alloca i8, align 1
  %"control value 30.250" = alloca i8, align 1
  %"control value 30.251" = alloca i8, align 1
  %"control value 30.252" = alloca i8, align 1
  %"control value 30.253" = alloca ptr, align 4
  %"control value 30.254" = alloca i32, align 4
  %"control value 30.255" = alloca i32, align 4
  %"control value 30.256" = alloca ptr, align 4
  %"control value 30.257" = alloca ptr, align 4
  %"control value 30.258" = alloca i32, align 4
  %"control value 30.259" = alloca i32, align 4
  %"control value 30.260" = alloca i8, align 1
  %"control value 30.261" = alloca i32, align 4
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %width, align 1
  store ptr %2, ptr %output, align 1
  store ptr %layout, ptr %"control value 30.0", align 1
  %3 = load i32, ptr %width, align 1
  store i32 %3, ptr %"control value 30.2", align 1
  store ptr %"control value 30.1", ptr %"control value 30.3", align 1
  %4 = load i32, ptr %"control value 30.2", align 1
  %5 = load ptr, ptr %"control value 30.3", align 1
  call void @tower.fn.float_layout(i32 %4, ptr %5)
  %6 = load ptr, ptr %"control value 30.0", align 1
  store ptr %6, ptr %"control value 30.4", align 1
  store ptr %"control value 30.1", ptr %"control value 30.5", align 1
  %7 = load ptr, ptr %"control value 30.4", align 1
  store ptr %7, ptr %"control value 30.6", align 1
  %8 = load ptr, ptr %"control value 30.6", align 1
  %9 = getelementptr i8, ptr %8, i32 0
  store ptr %9, ptr %"control value 30.7", align 1
  %10 = load ptr, ptr %"control value 30.5", align 1
  store ptr %10, ptr %"control value 30.8", align 1
  %11 = load ptr, ptr %"control value 30.8", align 1
  %12 = getelementptr i8, ptr %11, i32 0
  store ptr %12, ptr %"control value 30.9", align 1
  %13 = load ptr, ptr %"control value 30.9", align 1
  %14 = load i32, ptr %13, align 1
  store i32 %14, ptr %"control value 30.10", align 1
  %15 = load ptr, ptr %"control value 30.7", align 1
  %16 = load i32, ptr %"control value 30.10", align 1
  store i32 %16, ptr %15, align 1
  %17 = load ptr, ptr %"control value 30.4", align 1
  store ptr %17, ptr %"control value 30.11", align 1
  %18 = load ptr, ptr %"control value 30.11", align 1
  %19 = getelementptr i8, ptr %18, i32 4
  store ptr %19, ptr %"control value 30.12", align 1
  %20 = load ptr, ptr %"control value 30.5", align 1
  store ptr %20, ptr %"control value 30.13", align 1
  %21 = load ptr, ptr %"control value 30.13", align 1
  %22 = getelementptr i8, ptr %21, i32 4
  store ptr %22, ptr %"control value 30.14", align 1
  %23 = load ptr, ptr %"control value 30.14", align 1
  %24 = load i32, ptr %23, align 1
  store i32 %24, ptr %"control value 30.15", align 1
  %25 = load ptr, ptr %"control value 30.12", align 1
  %26 = load i32, ptr %"control value 30.15", align 1
  store i32 %26, ptr %25, align 1
  %27 = load ptr, ptr %"control value 30.4", align 1
  store ptr %27, ptr %"control value 30.16", align 1
  %28 = load ptr, ptr %"control value 30.16", align 1
  %29 = getelementptr i8, ptr %28, i32 8
  store ptr %29, ptr %"control value 30.17", align 1
  %30 = load ptr, ptr %"control value 30.5", align 1
  store ptr %30, ptr %"control value 30.18", align 1
  %31 = load ptr, ptr %"control value 30.18", align 1
  %32 = getelementptr i8, ptr %31, i32 8
  store ptr %32, ptr %"control value 30.19", align 1
  %33 = load ptr, ptr %"control value 30.19", align 1
  %34 = load i64, ptr %33, align 1
  store i64 %34, ptr %"control value 30.20", align 1
  %35 = load ptr, ptr %"control value 30.17", align 1
  %36 = load i64, ptr %"control value 30.20", align 1
  store i64 %36, ptr %35, align 1
  %37 = load ptr, ptr %"control value 30.4", align 1
  store ptr %37, ptr %"control value 30.21", align 1
  %38 = load ptr, ptr %"control value 30.21", align 1
  %39 = getelementptr i8, ptr %38, i32 16
  store ptr %39, ptr %"control value 30.22", align 1
  %40 = load ptr, ptr %"control value 30.5", align 1
  store ptr %40, ptr %"control value 30.23", align 1
  %41 = load ptr, ptr %"control value 30.23", align 1
  %42 = getelementptr i8, ptr %41, i32 16
  store ptr %42, ptr %"control value 30.24", align 1
  %43 = load ptr, ptr %"control value 30.24", align 1
  %44 = load i64, ptr %43, align 1
  store i64 %44, ptr %"control value 30.25", align 1
  %45 = load ptr, ptr %"control value 30.22", align 1
  %46 = load i64, ptr %"control value 30.25", align 1
  store i64 %46, ptr %45, align 1
  store ptr %value, ptr %"control value 30.26", align 1
  %47 = load i64, ptr %raw, align 1
  store i64 %47, ptr %"control value 30.28", align 1
  store ptr %"control value 30.29", ptr %"control value 30.30", align 1
  store ptr %layout, ptr %"control value 30.31", align 1
  %48 = load ptr, ptr %"control value 30.30", align 1
  store ptr %48, ptr %"control value 30.32", align 1
  %49 = load ptr, ptr %"control value 30.32", align 1
  %50 = getelementptr i8, ptr %49, i32 0
  store ptr %50, ptr %"control value 30.33", align 1
  %51 = load ptr, ptr %"control value 30.31", align 1
  store ptr %51, ptr %"control value 30.34", align 1
  %52 = load ptr, ptr %"control value 30.34", align 1
  %53 = getelementptr i8, ptr %52, i32 0
  store ptr %53, ptr %"control value 30.35", align 1
  %54 = load ptr, ptr %"control value 30.35", align 1
  %55 = load i32, ptr %54, align 1
  store i32 %55, ptr %"control value 30.36", align 1
  %56 = load ptr, ptr %"control value 30.33", align 1
  %57 = load i32, ptr %"control value 30.36", align 1
  store i32 %57, ptr %56, align 1
  %58 = load ptr, ptr %"control value 30.30", align 1
  store ptr %58, ptr %"control value 30.37", align 1
  %59 = load ptr, ptr %"control value 30.37", align 1
  %60 = getelementptr i8, ptr %59, i32 4
  store ptr %60, ptr %"control value 30.38", align 1
  %61 = load ptr, ptr %"control value 30.31", align 1
  store ptr %61, ptr %"control value 30.39", align 1
  %62 = load ptr, ptr %"control value 30.39", align 1
  %63 = getelementptr i8, ptr %62, i32 4
  store ptr %63, ptr %"control value 30.40", align 1
  %64 = load ptr, ptr %"control value 30.40", align 1
  %65 = load i32, ptr %64, align 1
  store i32 %65, ptr %"control value 30.41", align 1
  %66 = load ptr, ptr %"control value 30.38", align 1
  %67 = load i32, ptr %"control value 30.41", align 1
  store i32 %67, ptr %66, align 1
  %68 = load ptr, ptr %"control value 30.30", align 1
  store ptr %68, ptr %"control value 30.42", align 1
  %69 = load ptr, ptr %"control value 30.42", align 1
  %70 = getelementptr i8, ptr %69, i32 8
  store ptr %70, ptr %"control value 30.43", align 1
  %71 = load ptr, ptr %"control value 30.31", align 1
  store ptr %71, ptr %"control value 30.44", align 1
  %72 = load ptr, ptr %"control value 30.44", align 1
  %73 = getelementptr i8, ptr %72, i32 8
  store ptr %73, ptr %"control value 30.45", align 1
  %74 = load ptr, ptr %"control value 30.45", align 1
  %75 = load i64, ptr %74, align 1
  store i64 %75, ptr %"control value 30.46", align 1
  %76 = load ptr, ptr %"control value 30.43", align 1
  %77 = load i64, ptr %"control value 30.46", align 1
  store i64 %77, ptr %76, align 1
  %78 = load ptr, ptr %"control value 30.30", align 1
  store ptr %78, ptr %"control value 30.47", align 1
  %79 = load ptr, ptr %"control value 30.47", align 1
  %80 = getelementptr i8, ptr %79, i32 16
  store ptr %80, ptr %"control value 30.48", align 1
  %81 = load ptr, ptr %"control value 30.31", align 1
  store ptr %81, ptr %"control value 30.49", align 1
  %82 = load ptr, ptr %"control value 30.49", align 1
  %83 = getelementptr i8, ptr %82, i32 16
  store ptr %83, ptr %"control value 30.50", align 1
  %84 = load ptr, ptr %"control value 30.50", align 1
  %85 = load i64, ptr %84, align 1
  store i64 %85, ptr %"control value 30.51", align 1
  %86 = load ptr, ptr %"control value 30.48", align 1
  %87 = load i64, ptr %"control value 30.51", align 1
  store i64 %87, ptr %86, align 1
  store ptr %"control value 30.29", ptr %"control value 30.52", align 1
  store ptr %"control value 30.27", ptr %"control value 30.53", align 1
  %88 = load i64, ptr %"control value 30.28", align 1
  %89 = load ptr, ptr %"control value 30.52", align 1
  %90 = load ptr, ptr %"control value 30.53", align 1
  call void @tower.fn.float_unpack(i64 %88, ptr %89, ptr %90)
  %91 = load ptr, ptr %"control value 30.26", align 1
  store ptr %91, ptr %"control value 30.54", align 1
  store ptr %"control value 30.27", ptr %"control value 30.55", align 1
  %92 = load ptr, ptr %"control value 30.54", align 1
  store ptr %92, ptr %"control value 30.56", align 1
  %93 = load ptr, ptr %"control value 30.56", align 1
  %94 = getelementptr i8, ptr %93, i32 0
  store ptr %94, ptr %"control value 30.57", align 1
  %95 = load ptr, ptr %"control value 30.55", align 1
  store ptr %95, ptr %"control value 30.58", align 1
  %96 = load ptr, ptr %"control value 30.58", align 1
  %97 = getelementptr i8, ptr %96, i32 0
  store ptr %97, ptr %"control value 30.59", align 1
  %98 = load ptr, ptr %"control value 30.59", align 1
  %99 = load i8, ptr %98, align 1
  store i8 %99, ptr %"control value 30.60", align 1
  %100 = load ptr, ptr %"control value 30.57", align 1
  %101 = load i8, ptr %"control value 30.60", align 1
  store i8 %101, ptr %100, align 1
  %102 = load ptr, ptr %"control value 30.54", align 1
  store ptr %102, ptr %"control value 30.61", align 1
  %103 = load ptr, ptr %"control value 30.61", align 1
  %104 = getelementptr i8, ptr %103, i32 4
  store ptr %104, ptr %"control value 30.62", align 1
  %105 = load ptr, ptr %"control value 30.55", align 1
  store ptr %105, ptr %"control value 30.63", align 1
  %106 = load ptr, ptr %"control value 30.63", align 1
  %107 = getelementptr i8, ptr %106, i32 4
  store ptr %107, ptr %"control value 30.64", align 1
  %108 = load ptr, ptr %"control value 30.64", align 1
  %109 = load i32, ptr %108, align 1
  store i32 %109, ptr %"control value 30.65", align 1
  %110 = load ptr, ptr %"control value 30.62", align 1
  %111 = load i32, ptr %"control value 30.65", align 1
  store i32 %111, ptr %110, align 1
  %112 = load ptr, ptr %"control value 30.54", align 1
  store ptr %112, ptr %"control value 30.66", align 1
  %113 = load ptr, ptr %"control value 30.66", align 1
  %114 = getelementptr i8, ptr %113, i32 8
  store ptr %114, ptr %"control value 30.67", align 1
  %115 = load ptr, ptr %"control value 30.55", align 1
  store ptr %115, ptr %"control value 30.68", align 1
  %116 = load ptr, ptr %"control value 30.68", align 1
  %117 = getelementptr i8, ptr %116, i32 8
  store ptr %117, ptr %"control value 30.69", align 1
  %118 = load ptr, ptr %"control value 30.69", align 1
  %119 = load i64, ptr %118, align 1
  store i64 %119, ptr %"control value 30.70", align 1
  %120 = load ptr, ptr %"control value 30.67", align 1
  %121 = load i64, ptr %"control value 30.70", align 1
  store i64 %121, ptr %120, align 1
  %122 = load ptr, ptr %"control value 30.54", align 1
  store ptr %122, ptr %"control value 30.71", align 1
  %123 = load ptr, ptr %"control value 30.71", align 1
  %124 = getelementptr i8, ptr %123, i32 16
  store ptr %124, ptr %"control value 30.72", align 1
  %125 = load ptr, ptr %"control value 30.55", align 1
  store ptr %125, ptr %"control value 30.73", align 1
  %126 = load ptr, ptr %"control value 30.73", align 1
  %127 = getelementptr i8, ptr %126, i32 16
  store ptr %127, ptr %"control value 30.74", align 1
  %128 = load ptr, ptr %"control value 30.74", align 1
  %129 = load i32, ptr %128, align 1
  store i32 %129, ptr %"control value 30.75", align 1
  %130 = load ptr, ptr %"control value 30.72", align 1
  %131 = load i32, ptr %"control value 30.75", align 1
  store i32 %131, ptr %130, align 1
  %132 = getelementptr i8, ptr %value, i32 4
  %133 = load i32, ptr %132, align 1
  store i32 %133, ptr %"control value 30.76", align 1
  %134 = load i32, ptr %"control value 30.76", align 1
  %135 = icmp eq i32 %134, 0
  %136 = zext i1 %135 to i8
  store i8 %136, ptr %"control value 30.77", align 1
  %137 = load i8, ptr %"control value 30.77", align 1
  %138 = icmp ne i8 %137, 0
  br i1 %138, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %139 = load ptr, ptr %output, align 1
  store ptr %139, ptr %"control value 30.78", align 1
  %140 = getelementptr i8, ptr %value, i32 0
  %141 = load i8, ptr %140, align 1
  store i8 %141, ptr %"control value 30.79", align 1
  %142 = load ptr, ptr %"control value 30.78", align 1
  %143 = load i8, ptr %"control value 30.79", align 1
  %144 = call i32 @tower.fn.float_text_digits(ptr %142, ptr @tower.string.4, i32 1, i32 0, i8 zeroext %143)
  store i32 %144, ptr %"control value 30.80", align 1
  %145 = load i32, ptr %"control value 30.80", align 1
  ret i32 %145

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %146 = getelementptr i8, ptr %value, i32 4
  %147 = load i32, ptr %146, align 1
  store i32 %147, ptr %"control value 30.81", align 1
  %148 = load i32, ptr %"control value 30.81", align 1
  %149 = icmp eq i32 %148, 3
  %150 = zext i1 %149 to i8
  store i8 %150, ptr %"control value 30.82", align 1
  %151 = load i8, ptr %"control value 30.82", align 1
  store i8 %151, ptr %"control value 30.83", align 1
  %152 = load i8, ptr %"control value 30.82", align 1
  %153 = icmp ne i8 %152, 0
  br i1 %153, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end
  br label %if.end6

if.else5:                                         ; preds = %if.end
  %154 = getelementptr i8, ptr %value, i32 4
  %155 = load i32, ptr %154, align 1
  store i32 %155, ptr %"control value 30.84", align 1
  %156 = load i32, ptr %"control value 30.84", align 1
  %157 = icmp eq i32 %156, 2
  %158 = zext i1 %157 to i8
  store i8 %158, ptr %"control value 30.85", align 1
  %159 = load i8, ptr %"control value 30.85", align 1
  store i8 %159, ptr %"control value 30.83", align 1
  br label %if.end6

if.end6:                                          ; preds = %if.else5, %if.body4
  %160 = load i8, ptr %"control value 30.83", align 1
  %161 = icmp ne i8 %160, 0
  br i1 %161, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %162 = getelementptr i8, ptr %value, i32 4
  %163 = load i32, ptr %162, align 1
  store i32 %163, ptr %"control value 30.86", align 1
  %164 = load i32, ptr %"control value 30.86", align 1
  %165 = icmp eq i32 %164, 3
  %166 = zext i1 %165 to i8
  store i8 %166, ptr %"control value 30.87", align 1
  store ptr null, ptr %"control value 30.88", align 1
  %167 = load i8, ptr %"control value 30.87", align 1
  %168 = icmp ne i8 %167, 0
  br i1 %168, label %if.body10, label %if.else11

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  store ptr %number, ptr %"control value 30.109", align 1
  %169 = getelementptr i8, ptr %value, i32 8
  %170 = load i64, ptr %169, align 1
  store i64 %170, ptr %"control value 30.110", align 1
  %171 = load ptr, ptr %"control value 30.109", align 1
  %172 = load i64, ptr %"control value 30.110", align 1
  call void @tower.fn.float_big_set(ptr %171, i64 %172)
  %173 = getelementptr i8, ptr %value, i32 16
  %174 = load i32, ptr %173, align 1
  store i32 %174, ptr %"control value 30.111", align 1
  %175 = getelementptr i8, ptr %layout, i32 0
  %176 = load i32, ptr %175, align 1
  store i32 %176, ptr %"control value 30.112", align 1
  %177 = load i32, ptr %"control value 30.112", align 1
  %178 = zext i32 %177 to i64
  %179 = icmp ule i64 %178, 2147483647
  %180 = and i1 true, %179
  br i1 %180, label %valid, label %error

if.body10:                                        ; preds = %if.body7
  store ptr @tower.string.5, ptr %"control value 30.88", align 1
  br label %if.end12

if.else11:                                        ; preds = %if.body7
  %181 = getelementptr i8, ptr %value, i32 0
  %182 = load i8, ptr %181, align 1
  store i8 %182, ptr %"control value 30.89", align 1
  store ptr null, ptr %"control value 30.90", align 1
  %183 = load i8, ptr %"control value 30.89", align 1
  %184 = icmp ne i8 %183, 0
  br i1 %184, label %if.body13, label %if.else14

if.end12:                                         ; preds = %if.end15, %if.body10
  %185 = load ptr, ptr %"control value 30.88", align 1
  store ptr %185, ptr %text, align 1
  store i32 0, ptr %end, align 1
  br label %loop

if.body13:                                        ; preds = %if.else11
  store ptr @tower.string.6, ptr %"control value 30.90", align 1
  br label %if.end15

if.else14:                                        ; preds = %if.else11
  store ptr @tower.string.7, ptr %"control value 30.90", align 1
  br label %if.end15

if.end15:                                         ; preds = %if.else14, %if.body13
  %186 = load ptr, ptr %"control value 30.90", align 1
  store ptr %186, ptr %"control value 30.88", align 1
  br label %if.end12

loop:                                             ; preds = %if.end18, %if.end12
  %187 = load ptr, ptr %text, align 1
  store ptr %187, ptr %"control value 30.91", align 1
  %188 = load i32, ptr %end, align 1
  store i32 %188, ptr %"control value 30.92", align 1
  %189 = load ptr, ptr %"control value 30.91", align 1
  %190 = load i32, ptr %"control value 30.92", align 1
  %191 = mul i32 %190, 1
  %192 = getelementptr i8, ptr %189, i32 %191
  %193 = load i8, ptr %192, align 1
  store i8 %193, ptr %"control value 30.93", align 1
  %194 = load i8, ptr %"control value 30.93", align 1
  %195 = icmp ne i8 %194, 0
  %196 = zext i1 %195 to i8
  store i8 %196, ptr %"control value 30.94", align 1
  %197 = load i8, ptr %"control value 30.94", align 1
  store i8 %197, ptr %"control check 30.0", align 1
  %198 = load i8, ptr %"control check 30.0", align 1
  store i8 %198, ptr %"control value 30.95", align 1
  %199 = load i8, ptr %"control value 30.95", align 1
  %200 = icmp ne i8 %199, 0
  br i1 %200, label %if.body16, label %if.else17

loop.end:                                         ; preds = %if.else17
  %201 = load ptr, ptr %output, align 1
  store ptr %201, ptr %"control value 30.105", align 1
  %202 = load i32, ptr %end, align 1
  store i32 %202, ptr %"control value 30.106", align 1
  %203 = load ptr, ptr %"control value 30.105", align 1
  %204 = load i32, ptr %"control value 30.106", align 1
  %205 = mul i32 %204, 1
  %206 = getelementptr i8, ptr %203, i32 %205
  store ptr %206, ptr %"control value 30.107", align 1
  %207 = load ptr, ptr %"control value 30.107", align 1
  store i8 0, ptr %207, align 1
  %208 = load i32, ptr %end, align 1
  store i32 %208, ptr %"control value 30.108", align 1
  %209 = load i32, ptr %"control value 30.108", align 1
  ret i32 %209

if.body16:                                        ; preds = %loop
  %210 = load ptr, ptr %output, align 1
  store ptr %210, ptr %"control value 30.96", align 1
  %211 = load i32, ptr %end, align 1
  store i32 %211, ptr %"control value 30.97", align 1
  %212 = load ptr, ptr %"control value 30.96", align 1
  %213 = load i32, ptr %"control value 30.97", align 1
  %214 = mul i32 %213, 1
  %215 = getelementptr i8, ptr %212, i32 %214
  store ptr %215, ptr %"control value 30.98", align 1
  %216 = load ptr, ptr %text, align 1
  store ptr %216, ptr %"control value 30.99", align 1
  %217 = load i32, ptr %end, align 1
  store i32 %217, ptr %"control value 30.100", align 1
  %218 = load ptr, ptr %"control value 30.99", align 1
  %219 = load i32, ptr %"control value 30.100", align 1
  %220 = mul i32 %219, 1
  %221 = getelementptr i8, ptr %218, i32 %220
  %222 = load i8, ptr %221, align 1
  store i8 %222, ptr %"control value 30.101", align 1
  %223 = load ptr, ptr %"control value 30.98", align 1
  %224 = load i8, ptr %"control value 30.101", align 1
  store i8 %224, ptr %223, align 1
  store ptr %end, ptr %"control value 30.102", align 1
  %225 = load ptr, ptr %"control value 30.102", align 1
  %226 = load i32, ptr %225, align 1
  store i32 %226, ptr %"control value 30.103", align 1
  %227 = load i32, ptr %"control value 30.103", align 1
  %228 = add i32 %227, 1
  store i32 %228, ptr %"control value 30.104", align 1
  %229 = load ptr, ptr %"control value 30.102", align 1
  %230 = load i32, ptr %"control value 30.104", align 1
  store i32 %230, ptr %229, align 1
  br label %if.end18

if.else17:                                        ; preds = %loop
  br label %loop.end

if.end18:                                         ; preds = %if.body16
  br label %loop

valid:                                            ; preds = %if.end9
  store i32 %177, ptr %"control value 30.113", align 1
  %231 = load i32, ptr %"control value 30.111", align 1
  %232 = load i32, ptr %"control value 30.113", align 1
  %233 = sub i32 %231, %232
  store i32 %233, ptr %"control value 30.114", align 1
  %234 = load i32, ptr %"control value 30.114", align 1
  store i32 %234, ptr %binary_power, align 1
  store i32 0, ptr %scale, align 1
  %235 = load i32, ptr %binary_power, align 1
  store i32 %235, ptr %"control value 30.115", align 1
  %236 = load i32, ptr %"control value 30.115", align 1
  %237 = icmp sge i32 %236, 0
  %238 = zext i1 %237 to i8
  store i8 %238, ptr %"control value 30.116", align 1
  %239 = load i8, ptr %"control value 30.116", align 1
  %240 = icmp ne i8 %239, 0
  br i1 %240, label %if.body19, label %if.else20

error:                                            ; preds = %if.end9
  call void @tower_trap(ptr @68, i32 43041)
  unreachable

if.body19:                                        ; preds = %valid
  store ptr %number, ptr %"control value 30.117", align 1
  %241 = load i32, ptr %binary_power, align 1
  store i32 %241, ptr %"control value 30.118", align 1
  %242 = load i32, ptr %"control value 30.118", align 1
  %243 = sext i32 %242 to i64
  %244 = icmp sge i64 %243, 0
  %245 = icmp ule i64 %243, 4294967295
  %246 = and i1 %244, %245
  br i1 %246, label %valid22, label %error23

if.else20:                                        ; preds = %valid
  store ptr %scale, ptr %"control value 30.120", align 1
  %247 = load i32, ptr %binary_power, align 1
  store i32 %247, ptr %"control value 30.121", align 1
  %248 = load i32, ptr %"control value 30.121", align 1
  %249 = sub i32 0, %248
  store i32 %249, ptr %"control value 30.122", align 1
  %250 = load ptr, ptr %"control value 30.120", align 1
  %251 = load i32, ptr %"control value 30.122", align 1
  store i32 %251, ptr %250, align 1
  store i32 0, ptr %i, align 1
  br label %loop24

if.end21:                                         ; preds = %loop.end25, %valid22
  store i32 0, ptr %count, align 1
  br label %loop29

valid22:                                          ; preds = %if.body19
  store i32 %242, ptr %"control value 30.119", align 1
  %252 = load ptr, ptr %"control value 30.117", align 1
  %253 = load i32, ptr %"control value 30.119", align 1
  call void @tower.fn.float_big_shift(ptr %252, i32 %253)
  br label %if.end21

error23:                                          ; preds = %if.body19
  call void @tower_trap(ptr @69, i32 43739)
  unreachable

loop24:                                           ; preds = %if.end28, %if.else20
  %254 = load i32, ptr %i, align 1
  store i32 %254, ptr %"control value 30.123", align 1
  %255 = load i32, ptr %scale, align 1
  store i32 %255, ptr %"control value 30.124", align 1
  %256 = load i32, ptr %"control value 30.123", align 1
  %257 = load i32, ptr %"control value 30.124", align 1
  %258 = icmp slt i32 %256, %257
  %259 = zext i1 %258 to i8
  store i8 %259, ptr %"control value 30.125", align 1
  %260 = load i8, ptr %"control value 30.125", align 1
  store i8 %260, ptr %"control check 30.1", align 1
  %261 = load i8, ptr %"control check 30.1", align 1
  store i8 %261, ptr %"control value 30.126", align 1
  %262 = load i8, ptr %"control value 30.126", align 1
  %263 = icmp ne i8 %262, 0
  br i1 %263, label %if.body26, label %if.else27

loop.end25:                                       ; preds = %if.else27
  br label %if.end21

if.body26:                                        ; preds = %loop24
  store ptr %number, ptr %"control value 30.127", align 1
  store i32 5, ptr %"control value 30.128", align 1
  %264 = load ptr, ptr %"control value 30.127", align 1
  %265 = load i32, ptr %"control value 30.128", align 1
  call void @tower.fn.float_big_multiply(ptr %264, i32 %265, i32 0)
  br label %if.end28

if.else27:                                        ; preds = %loop24
  br label %loop.end25

if.end28:                                         ; preds = %if.body26
  store ptr %i, ptr %"control value 30.129", align 1
  %266 = load ptr, ptr %"control value 30.129", align 1
  %267 = load i32, ptr %266, align 1
  store i32 %267, ptr %"control value 30.130", align 1
  %268 = load i32, ptr %"control value 30.130", align 1
  %269 = add i32 %268, 1
  store i32 %269, ptr %"control value 30.131", align 1
  %270 = load ptr, ptr %"control value 30.129", align 1
  %271 = load i32, ptr %"control value 30.131", align 1
  store i32 %271, ptr %270, align 1
  br label %loop24

loop29:                                           ; preds = %if.end33, %if.end21
  store ptr %count, ptr %"control value 30.132", align 1
  %272 = load ptr, ptr %"control value 30.132", align 1
  %273 = load i32, ptr %272, align 1
  store i32 %273, ptr %"control value 30.133", align 1
  %274 = load i32, ptr %"control value 30.133", align 1
  %275 = add i32 %274, 1
  store i32 %275, ptr %"control value 30.134", align 1
  %276 = load ptr, ptr %"control value 30.132", align 1
  %277 = load i32, ptr %"control value 30.134", align 1
  store i32 %277, ptr %276, align 1
  %278 = load i32, ptr %"control value 30.133", align 1
  %279 = mul i32 %278, 1
  %280 = getelementptr i8, ptr %exact, i32 %279
  store ptr %280, ptr %"control value 30.135", align 1
  store ptr %number, ptr %"control value 30.136", align 1
  %281 = load ptr, ptr %"control value 30.136", align 1
  %282 = call zeroext i8 @tower.fn.float_big_decimal(ptr %281)
  store i8 %282, ptr %"control value 30.137", align 1
  %283 = load ptr, ptr %"control value 30.135", align 1
  %284 = load i8, ptr %"control value 30.137", align 1
  store i8 %284, ptr %283, align 1
  %285 = getelementptr i8, ptr %number, i32 2048
  %286 = load i32, ptr %285, align 1
  store i32 %286, ptr %"control value 30.138", align 1
  %287 = load i32, ptr %"control value 30.138", align 1
  %288 = icmp eq i32 %287, 0
  %289 = zext i1 %288 to i8
  store i8 %289, ptr %"control value 30.139", align 1
  %290 = load i8, ptr %"control value 30.139", align 1
  %291 = icmp ne i8 %290, 0
  br i1 %291, label %if.body31, label %if.else32

loop.end30:                                       ; preds = %if.body31
  %292 = getelementptr i8, ptr %value, i32 4
  %293 = load i32, ptr %292, align 1
  store i32 %293, ptr %"control value 30.140", align 1
  %294 = load i32, ptr %"control value 30.140", align 1
  %295 = icmp eq i32 %294, 0
  %296 = zext i1 %295 to i8
  store i8 %296, ptr %"control value 30.141", align 1
  store i32 0, ptr %"control value 30.142", align 1
  %297 = load i8, ptr %"control value 30.141", align 1
  %298 = icmp ne i8 %297, 0
  br i1 %298, label %if.body34, label %if.else35

if.body31:                                        ; preds = %loop29
  br label %loop.end30

if.else32:                                        ; preds = %loop29
  br label %if.end33

if.end33:                                         ; preds = %if.else32
  br label %loop29

if.body34:                                        ; preds = %loop.end30
  store i32 0, ptr %"control value 30.142", align 1
  br label %if.end36

if.else35:                                        ; preds = %loop.end30
  %299 = load i32, ptr %count, align 1
  store i32 %299, ptr %"control value 30.143", align 1
  %300 = load i32, ptr %"control value 30.143", align 1
  %301 = zext i32 %300 to i64
  %302 = icmp ule i64 %301, 2147483647
  %303 = and i1 true, %302
  br i1 %303, label %valid37, label %error38

if.end36:                                         ; preds = %valid37, %if.body34
  %304 = load i32, ptr %"control value 30.142", align 1
  store i32 %304, ptr %exponent, align 1
  %305 = load i32, ptr %width, align 1
  store i32 %305, ptr %"control value 30.148", align 1
  store i32 32, ptr %"control value 30.149", align 1
  %306 = load i32, ptr %"control value 30.148", align 1
  %307 = load i32, ptr %"control value 30.149", align 1
  %308 = icmp eq i32 %306, %307
  %309 = zext i1 %308 to i8
  store i8 %309, ptr %"control value 30.150", align 1
  store i32 0, ptr %"control value 30.151", align 1
  %310 = load i8, ptr %"control value 30.150", align 1
  %311 = icmp ne i8 %310, 0
  br i1 %311, label %if.body39, label %if.else40

valid37:                                          ; preds = %if.else35
  store i32 %300, ptr %"control value 30.144", align 1
  %312 = load i32, ptr %scale, align 1
  store i32 %312, ptr %"control value 30.145", align 1
  %313 = load i32, ptr %"control value 30.144", align 1
  %314 = load i32, ptr %"control value 30.145", align 1
  %315 = sub i32 %313, %314
  store i32 %315, ptr %"control value 30.146", align 1
  %316 = load i32, ptr %"control value 30.146", align 1
  %317 = sub i32 %316, 1
  store i32 %317, ptr %"control value 30.147", align 1
  %318 = load i32, ptr %"control value 30.147", align 1
  store i32 %318, ptr %"control value 30.142", align 1
  br label %if.end36

error38:                                          ; preds = %if.else35
  call void @tower_trap(ptr @70, i32 43041)
  unreachable

if.body39:                                        ; preds = %if.end36
  store i32 9, ptr %"control value 30.152", align 1
  %319 = load i32, ptr %"control value 30.152", align 1
  store i32 %319, ptr %"control value 30.151", align 1
  br label %if.end41

if.else40:                                        ; preds = %if.end36
  store i32 17, ptr %"control value 30.153", align 1
  %320 = load i32, ptr %"control value 30.153", align 1
  store i32 %320, ptr %"control value 30.151", align 1
  br label %if.end41

if.end41:                                         ; preds = %if.else40, %if.body39
  %321 = load i32, ptr %"control value 30.151", align 1
  store i32 %321, ptr %limit, align 1
  %322 = load i32, ptr %count, align 1
  store i32 %322, ptr %"control value 30.154", align 1
  %323 = load i32, ptr %limit, align 1
  store i32 %323, ptr %"control value 30.155", align 1
  %324 = load i32, ptr %"control value 30.154", align 1
  %325 = load i32, ptr %"control value 30.155", align 1
  %326 = icmp ult i32 %324, %325
  %327 = zext i1 %326 to i8
  store i8 %327, ptr %"control value 30.156", align 1
  store i32 0, ptr %"control value 30.157", align 1
  %328 = load i8, ptr %"control value 30.156", align 1
  %329 = icmp ne i8 %328, 0
  br i1 %329, label %if.body42, label %if.else43

if.body42:                                        ; preds = %if.end41
  %330 = load i32, ptr %count, align 1
  store i32 %330, ptr %"control value 30.158", align 1
  %331 = load i32, ptr %"control value 30.158", align 1
  store i32 %331, ptr %"control value 30.157", align 1
  br label %if.end44

if.else43:                                        ; preds = %if.end41
  %332 = load i32, ptr %limit, align 1
  store i32 %332, ptr %"control value 30.159", align 1
  %333 = load i32, ptr %"control value 30.159", align 1
  store i32 %333, ptr %"control value 30.157", align 1
  br label %if.end44

if.end44:                                         ; preds = %if.else43, %if.body42
  %334 = load i32, ptr %"control value 30.157", align 1
  store i32 %334, ptr %length, align 1
  store i32 0, ptr %i1, align 1
  br label %loop45

loop45:                                           ; preds = %if.end49, %if.end44
  %335 = load i32, ptr %i1, align 1
  store i32 %335, ptr %"control value 30.160", align 1
  %336 = load i32, ptr %length, align 1
  store i32 %336, ptr %"control value 30.161", align 1
  %337 = load i32, ptr %"control value 30.160", align 1
  %338 = load i32, ptr %"control value 30.161", align 1
  %339 = icmp ult i32 %337, %338
  %340 = zext i1 %339 to i8
  store i8 %340, ptr %"control value 30.162", align 1
  %341 = load i8, ptr %"control value 30.162", align 1
  store i8 %341, ptr %"control check 30.2", align 1
  %342 = load i8, ptr %"control check 30.2", align 1
  store i8 %342, ptr %"control value 30.163", align 1
  %343 = load i8, ptr %"control value 30.163", align 1
  %344 = icmp ne i8 %343, 0
  br i1 %344, label %if.body47, label %if.else48

loop.end46:                                       ; preds = %if.else48
  %345 = load i32, ptr %count, align 1
  store i32 %345, ptr %"control value 30.174", align 1
  %346 = load i32, ptr %length, align 1
  store i32 %346, ptr %"control value 30.175", align 1
  %347 = load i32, ptr %"control value 30.174", align 1
  %348 = load i32, ptr %"control value 30.175", align 1
  %349 = icmp ugt i32 %347, %348
  %350 = zext i1 %349 to i8
  store i8 %350, ptr %"control value 30.176", align 1
  %351 = load i8, ptr %"control value 30.176", align 1
  %352 = icmp ne i8 %351, 0
  br i1 %352, label %if.body50, label %if.else51

if.body47:                                        ; preds = %loop45
  %353 = load i32, ptr %i1, align 1
  store i32 %353, ptr %"control value 30.164", align 1
  %354 = load i32, ptr %"control value 30.164", align 1
  %355 = mul i32 %354, 1
  %356 = getelementptr i8, ptr %digits, i32 %355
  store ptr %356, ptr %"control value 30.165", align 1
  %357 = load i32, ptr %count, align 1
  store i32 %357, ptr %"control value 30.166", align 1
  %358 = load i32, ptr %i1, align 1
  store i32 %358, ptr %"control value 30.167", align 1
  %359 = load i32, ptr %"control value 30.166", align 1
  %360 = load i32, ptr %"control value 30.167", align 1
  %361 = sub i32 %359, %360
  store i32 %361, ptr %"control value 30.168", align 1
  %362 = load i32, ptr %"control value 30.168", align 1
  %363 = sub i32 %362, 1
  store i32 %363, ptr %"control value 30.169", align 1
  %364 = load i32, ptr %"control value 30.169", align 1
  %365 = mul i32 %364, 1
  %366 = getelementptr i8, ptr %exact, i32 %365
  %367 = load i8, ptr %366, align 1
  store i8 %367, ptr %"control value 30.170", align 1
  %368 = load ptr, ptr %"control value 30.165", align 1
  %369 = load i8, ptr %"control value 30.170", align 1
  store i8 %369, ptr %368, align 1
  br label %if.end49

if.else48:                                        ; preds = %loop45
  br label %loop.end46

if.end49:                                         ; preds = %if.body47
  store ptr %i1, ptr %"control value 30.171", align 1
  %370 = load ptr, ptr %"control value 30.171", align 1
  %371 = load i32, ptr %370, align 1
  store i32 %371, ptr %"control value 30.172", align 1
  %372 = load i32, ptr %"control value 30.172", align 1
  %373 = add i32 %372, 1
  store i32 %373, ptr %"control value 30.173", align 1
  %374 = load ptr, ptr %"control value 30.171", align 1
  %375 = load i32, ptr %"control value 30.173", align 1
  store i32 %375, ptr %374, align 1
  br label %loop45

if.body50:                                        ; preds = %loop.end46
  %376 = load i32, ptr %count, align 1
  store i32 %376, ptr %"control value 30.177", align 1
  %377 = load i32, ptr %length, align 1
  store i32 %377, ptr %"control value 30.178", align 1
  %378 = load i32, ptr %"control value 30.177", align 1
  %379 = load i32, ptr %"control value 30.178", align 1
  %380 = sub i32 %378, %379
  store i32 %380, ptr %"control value 30.179", align 1
  %381 = load i32, ptr %"control value 30.179", align 1
  %382 = sub i32 %381, 1
  store i32 %382, ptr %"control value 30.180", align 1
  %383 = load i32, ptr %"control value 30.180", align 1
  store i32 %383, ptr %last, align 1
  %384 = load i32, ptr %last, align 1
  store i32 %384, ptr %"control value 30.186", align 1
  %385 = load i32, ptr %"control value 30.186", align 1
  %386 = mul i32 %385, 1
  %387 = getelementptr i8, ptr %exact, i32 %386
  %388 = load i8, ptr %387, align 1
  store i8 %388, ptr %"control value 30.187", align 1
  store i8 53, ptr %"control value 30.188", align 1
  %389 = load i8, ptr %"control value 30.187", align 1
  %390 = load i8, ptr %"control value 30.188", align 1
  %391 = icmp ugt i8 %389, %390
  %392 = zext i1 %391 to i8
  store i8 %392, ptr %"control value 30.189", align 1
  %393 = load i8, ptr %"control value 30.189", align 1
  store i8 %393, ptr %up, align 1
  %394 = load i32, ptr %last, align 1
  store i32 %394, ptr %"control value 30.190", align 1
  %395 = load i32, ptr %"control value 30.190", align 1
  %396 = mul i32 %395, 1
  %397 = getelementptr i8, ptr %exact, i32 %396
  %398 = load i8, ptr %397, align 1
  store i8 %398, ptr %"control value 30.191", align 1
  store i8 53, ptr %"control value 30.192", align 1
  %399 = load i8, ptr %"control value 30.191", align 1
  %400 = load i8, ptr %"control value 30.192", align 1
  %401 = icmp eq i8 %399, %400
  %402 = zext i1 %401 to i8
  store i8 %402, ptr %"control value 30.193", align 1
  %403 = load i8, ptr %"control value 30.193", align 1
  %404 = icmp ne i8 %403, 0
  br i1 %404, label %if.body53, label %if.else54

if.else51:                                        ; preds = %loop.end46
  br label %if.end52

if.end52:                                         ; preds = %if.end66, %if.else51
  br label %loop78

if.body53:                                        ; preds = %if.body50
  store ptr %up, ptr %"control value 30.194", align 1
  %405 = load i32, ptr %length, align 1
  store i32 %405, ptr %"control value 30.195", align 1
  %406 = load i32, ptr %"control value 30.195", align 1
  %407 = sub i32 %406, 1
  store i32 %407, ptr %"control value 30.196", align 1
  %408 = load i32, ptr %"control value 30.196", align 1
  %409 = mul i32 %408, 1
  %410 = getelementptr i8, ptr %digits, i32 %409
  %411 = load i8, ptr %410, align 1
  store i8 %411, ptr %"control value 30.197", align 1
  %412 = load i8, ptr %"control value 30.197", align 1
  %413 = and i8 %412, 1
  store i8 %413, ptr %"control value 30.198", align 1
  %414 = load i8, ptr %"control value 30.198", align 1
  %415 = icmp ne i8 %414, 0
  %416 = zext i1 %415 to i8
  store i8 %416, ptr %"control value 30.199", align 1
  %417 = load ptr, ptr %"control value 30.194", align 1
  %418 = load i8, ptr %"control value 30.199", align 1
  store i8 %418, ptr %417, align 1
  store i32 0, ptr %i2, align 1
  br label %loop56

if.else54:                                        ; preds = %if.body50
  br label %if.end55

if.end55:                                         ; preds = %loop.end57, %if.else54
  %419 = load i8, ptr %up, align 1
  store i8 %419, ptr %"control value 30.215", align 1
  %420 = load i8, ptr %"control value 30.215", align 1
  %421 = icmp ne i8 %420, 0
  br i1 %421, label %if.body64, label %if.else65

loop56:                                           ; preds = %if.end60, %if.body53
  %422 = load i32, ptr %i2, align 1
  store i32 %422, ptr %"control value 30.200", align 1
  %423 = load i32, ptr %last, align 1
  store i32 %423, ptr %"control value 30.201", align 1
  %424 = load i32, ptr %"control value 30.200", align 1
  %425 = load i32, ptr %"control value 30.201", align 1
  %426 = icmp ult i32 %424, %425
  %427 = zext i1 %426 to i8
  store i8 %427, ptr %"control value 30.202", align 1
  %428 = load i8, ptr %"control value 30.202", align 1
  store i8 %428, ptr %"control check 30.3", align 1
  %429 = load i8, ptr %"control check 30.3", align 1
  store i8 %429, ptr %"control value 30.203", align 1
  %430 = load i8, ptr %"control value 30.203", align 1
  %431 = icmp ne i8 %430, 0
  br i1 %431, label %if.body58, label %if.else59

loop.end57:                                       ; preds = %if.else59
  br label %if.end55

if.body58:                                        ; preds = %loop56
  store ptr %up, ptr %"control value 30.204", align 1
  %432 = load ptr, ptr %"control value 30.204", align 1
  %433 = load i8, ptr %432, align 1
  store i8 %433, ptr %"control value 30.205", align 1
  %434 = load i8, ptr %"control value 30.205", align 1
  store i8 %434, ptr %"control value 30.206", align 1
  %435 = load i8, ptr %"control value 30.206", align 1
  store i8 %435, ptr %"control value 30.207", align 1
  %436 = load i8, ptr %"control value 30.206", align 1
  %437 = icmp ne i8 %436, 0
  br i1 %437, label %if.body61, label %if.else62

if.else59:                                        ; preds = %loop56
  br label %loop.end57

if.end60:                                         ; preds = %if.end63
  store ptr %i2, ptr %"control value 30.212", align 1
  %438 = load ptr, ptr %"control value 30.212", align 1
  %439 = load i32, ptr %438, align 1
  store i32 %439, ptr %"control value 30.213", align 1
  %440 = load i32, ptr %"control value 30.213", align 1
  %441 = add i32 %440, 1
  store i32 %441, ptr %"control value 30.214", align 1
  %442 = load ptr, ptr %"control value 30.212", align 1
  %443 = load i32, ptr %"control value 30.214", align 1
  store i32 %443, ptr %442, align 1
  br label %loop56

if.body61:                                        ; preds = %if.body58
  br label %if.end63

if.else62:                                        ; preds = %if.body58
  %444 = load i32, ptr %i2, align 1
  store i32 %444, ptr %"control value 30.208", align 1
  %445 = load i32, ptr %"control value 30.208", align 1
  %446 = mul i32 %445, 1
  %447 = getelementptr i8, ptr %exact, i32 %446
  %448 = load i8, ptr %447, align 1
  store i8 %448, ptr %"control value 30.209", align 1
  store i8 48, ptr %"control value 30.210", align 1
  %449 = load i8, ptr %"control value 30.209", align 1
  %450 = load i8, ptr %"control value 30.210", align 1
  %451 = icmp ne i8 %449, %450
  %452 = zext i1 %451 to i8
  store i8 %452, ptr %"control value 30.211", align 1
  %453 = load i8, ptr %"control value 30.211", align 1
  store i8 %453, ptr %"control value 30.207", align 1
  %454 = load ptr, ptr %"control value 30.204", align 1
  %455 = load i8, ptr %"control value 30.211", align 1
  store i8 %455, ptr %454, align 1
  br label %if.end63

if.end63:                                         ; preds = %if.else62, %if.body61
  br label %if.end60

if.body64:                                        ; preds = %if.end55
  %456 = load i32, ptr %length, align 1
  store i32 %456, ptr %"control value 30.216", align 1
  %457 = load i32, ptr %"control value 30.216", align 1
  store i32 %457, ptr %i3, align 1
  br label %loop67

if.else65:                                        ; preds = %if.end55
  br label %if.end66

if.end66:                                         ; preds = %if.end77, %if.else65
  br label %if.end52

loop67:                                           ; preds = %if.end74, %if.body64
  %458 = load i32, ptr %i3, align 1
  store i32 %458, ptr %"control value 30.217", align 1
  %459 = load i32, ptr %"control value 30.217", align 1
  %460 = icmp ne i32 %459, 0
  %461 = zext i1 %460 to i8
  store i8 %461, ptr %"control value 30.218", align 1
  %462 = load i8, ptr %"control value 30.218", align 1
  store i8 %462, ptr %"control value 30.219", align 1
  %463 = load i8, ptr %"control value 30.218", align 1
  %464 = icmp ne i8 %463, 0
  br i1 %464, label %if.body69, label %if.else70

loop.end68:                                       ; preds = %if.else73
  %465 = load i32, ptr %i3, align 1
  store i32 %465, ptr %"control value 30.231", align 1
  %466 = load i32, ptr %"control value 30.231", align 1
  %467 = icmp eq i32 %466, 0
  %468 = zext i1 %467 to i8
  store i8 %468, ptr %"control value 30.232", align 1
  %469 = load i8, ptr %"control value 30.232", align 1
  %470 = icmp ne i8 %469, 0
  br i1 %470, label %if.body75, label %if.else76

if.body69:                                        ; preds = %loop67
  %471 = load i32, ptr %i3, align 1
  store i32 %471, ptr %"control value 30.220", align 1
  %472 = load i32, ptr %"control value 30.220", align 1
  %473 = sub i32 %472, 1
  store i32 %473, ptr %"control value 30.221", align 1
  %474 = load i32, ptr %"control value 30.221", align 1
  %475 = mul i32 %474, 1
  %476 = getelementptr i8, ptr %digits, i32 %475
  %477 = load i8, ptr %476, align 1
  store i8 %477, ptr %"control value 30.222", align 1
  store i8 57, ptr %"control value 30.223", align 1
  %478 = load i8, ptr %"control value 30.222", align 1
  %479 = load i8, ptr %"control value 30.223", align 1
  %480 = icmp eq i8 %478, %479
  %481 = zext i1 %480 to i8
  store i8 %481, ptr %"control value 30.224", align 1
  %482 = load i8, ptr %"control value 30.224", align 1
  store i8 %482, ptr %"control value 30.219", align 1
  br label %if.end71

if.else70:                                        ; preds = %loop67
  br label %if.end71

if.end71:                                         ; preds = %if.else70, %if.body69
  %483 = load i8, ptr %"control value 30.219", align 1
  store i8 %483, ptr %"control check 30.4", align 1
  %484 = load i8, ptr %"control check 30.4", align 1
  store i8 %484, ptr %"control value 30.225", align 1
  %485 = load i8, ptr %"control value 30.225", align 1
  %486 = icmp ne i8 %485, 0
  br i1 %486, label %if.body72, label %if.else73

if.body72:                                        ; preds = %if.end71
  store ptr %i3, ptr %"control value 30.226", align 1
  %487 = load ptr, ptr %"control value 30.226", align 1
  %488 = load i32, ptr %487, align 1
  store i32 %488, ptr %"control value 30.227", align 1
  %489 = load i32, ptr %"control value 30.227", align 1
  %490 = sub i32 %489, 1
  store i32 %490, ptr %"control value 30.228", align 1
  %491 = load ptr, ptr %"control value 30.226", align 1
  %492 = load i32, ptr %"control value 30.228", align 1
  store i32 %492, ptr %491, align 1
  %493 = load i32, ptr %"control value 30.228", align 1
  %494 = mul i32 %493, 1
  %495 = getelementptr i8, ptr %digits, i32 %494
  store ptr %495, ptr %"control value 30.229", align 1
  store i8 48, ptr %"control value 30.230", align 1
  %496 = load ptr, ptr %"control value 30.229", align 1
  %497 = load i8, ptr %"control value 30.230", align 1
  store i8 %497, ptr %496, align 1
  br label %if.end74

if.else73:                                        ; preds = %if.end71
  br label %loop.end68

if.end74:                                         ; preds = %if.body72
  br label %loop67

if.body75:                                        ; preds = %loop.end68
  %498 = getelementptr i8, ptr %digits, i32 0
  store ptr %498, ptr %"control value 30.233", align 1
  store i8 48, ptr %"control value 30.234", align 1
  %499 = load i8, ptr %"control value 30.234", align 1
  %500 = add i8 %499, 1
  store i8 %500, ptr %"control value 30.235", align 1
  %501 = load ptr, ptr %"control value 30.233", align 1
  %502 = load i8, ptr %"control value 30.235", align 1
  store i8 %502, ptr %501, align 1
  store ptr %exponent, ptr %"control value 30.236", align 1
  %503 = load ptr, ptr %"control value 30.236", align 1
  %504 = load i32, ptr %503, align 1
  store i32 %504, ptr %"control value 30.237", align 1
  %505 = load i32, ptr %"control value 30.237", align 1
  %506 = add i32 %505, 1
  store i32 %506, ptr %"control value 30.238", align 1
  %507 = load ptr, ptr %"control value 30.236", align 1
  %508 = load i32, ptr %"control value 30.238", align 1
  store i32 %508, ptr %507, align 1
  br label %if.end77

if.else76:                                        ; preds = %loop.end68
  %509 = load i32, ptr %i3, align 1
  store i32 %509, ptr %"control value 30.239", align 1
  %510 = load i32, ptr %"control value 30.239", align 1
  %511 = sub i32 %510, 1
  store i32 %511, ptr %"control value 30.240", align 1
  %512 = load i32, ptr %"control value 30.240", align 1
  %513 = mul i32 %512, 1
  %514 = getelementptr i8, ptr %digits, i32 %513
  store ptr %514, ptr %"control value 30.241", align 1
  %515 = load ptr, ptr %"control value 30.241", align 1
  %516 = load i8, ptr %515, align 1
  store i8 %516, ptr %"control value 30.242", align 1
  %517 = load i8, ptr %"control value 30.242", align 1
  %518 = add i8 %517, 1
  store i8 %518, ptr %"control value 30.243", align 1
  %519 = load ptr, ptr %"control value 30.241", align 1
  %520 = load i8, ptr %"control value 30.243", align 1
  store i8 %520, ptr %519, align 1
  br label %if.end77

if.end77:                                         ; preds = %if.else76, %if.body75
  br label %if.end66

loop78:                                           ; preds = %if.end85, %if.end52
  %521 = load i32, ptr %length, align 1
  store i32 %521, ptr %"control value 30.244", align 1
  %522 = load i32, ptr %"control value 30.244", align 1
  %523 = icmp ugt i32 %522, 1
  %524 = zext i1 %523 to i8
  store i8 %524, ptr %"control value 30.245", align 1
  %525 = load i8, ptr %"control value 30.245", align 1
  store i8 %525, ptr %"control value 30.246", align 1
  %526 = load i8, ptr %"control value 30.245", align 1
  %527 = icmp ne i8 %526, 0
  br i1 %527, label %if.body80, label %if.else81

loop.end79:                                       ; preds = %if.else84
  %528 = load ptr, ptr %output, align 1
  store ptr %528, ptr %"control value 30.256", align 1
  %529 = getelementptr i8, ptr %digits, i32 0
  store ptr %529, ptr %"control value 30.257", align 1
  %530 = load i32, ptr %length, align 1
  store i32 %530, ptr %"control value 30.258", align 1
  %531 = load i32, ptr %exponent, align 1
  store i32 %531, ptr %"control value 30.259", align 1
  %532 = getelementptr i8, ptr %value, i32 0
  %533 = load i8, ptr %532, align 1
  store i8 %533, ptr %"control value 30.260", align 1
  %534 = load ptr, ptr %"control value 30.256", align 1
  %535 = load ptr, ptr %"control value 30.257", align 1
  %536 = load i32, ptr %"control value 30.258", align 1
  %537 = load i32, ptr %"control value 30.259", align 1
  %538 = load i8, ptr %"control value 30.260", align 1
  %539 = call i32 @tower.fn.float_text_digits(ptr %534, ptr %535, i32 %536, i32 %537, i8 zeroext %538)
  store i32 %539, ptr %"control value 30.261", align 1
  %540 = load i32, ptr %"control value 30.261", align 1
  ret i32 %540

if.body80:                                        ; preds = %loop78
  %541 = load i32, ptr %length, align 1
  store i32 %541, ptr %"control value 30.247", align 1
  %542 = load i32, ptr %"control value 30.247", align 1
  %543 = sub i32 %542, 1
  store i32 %543, ptr %"control value 30.248", align 1
  %544 = load i32, ptr %"control value 30.248", align 1
  %545 = mul i32 %544, 1
  %546 = getelementptr i8, ptr %digits, i32 %545
  %547 = load i8, ptr %546, align 1
  store i8 %547, ptr %"control value 30.249", align 1
  store i8 48, ptr %"control value 30.250", align 1
  %548 = load i8, ptr %"control value 30.249", align 1
  %549 = load i8, ptr %"control value 30.250", align 1
  %550 = icmp eq i8 %548, %549
  %551 = zext i1 %550 to i8
  store i8 %551, ptr %"control value 30.251", align 1
  %552 = load i8, ptr %"control value 30.251", align 1
  store i8 %552, ptr %"control value 30.246", align 1
  br label %if.end82

if.else81:                                        ; preds = %loop78
  br label %if.end82

if.end82:                                         ; preds = %if.else81, %if.body80
  %553 = load i8, ptr %"control value 30.246", align 1
  store i8 %553, ptr %"control check 30.5", align 1
  %554 = load i8, ptr %"control check 30.5", align 1
  store i8 %554, ptr %"control value 30.252", align 1
  %555 = load i8, ptr %"control value 30.252", align 1
  %556 = icmp ne i8 %555, 0
  br i1 %556, label %if.body83, label %if.else84

if.body83:                                        ; preds = %if.end82
  store ptr %length, ptr %"control value 30.253", align 1
  %557 = load ptr, ptr %"control value 30.253", align 1
  %558 = load i32, ptr %557, align 1
  store i32 %558, ptr %"control value 30.254", align 1
  %559 = load i32, ptr %"control value 30.254", align 1
  %560 = sub i32 %559, 1
  store i32 %560, ptr %"control value 30.255", align 1
  %561 = load ptr, ptr %"control value 30.253", align 1
  %562 = load i32, ptr %"control value 30.255", align 1
  store i32 %562, ptr %561, align 1
  br label %if.end85

if.else84:                                        ; preds = %if.end82
  br label %loop.end79

if.end85:                                         ; preds = %if.body83
  br label %loop78
}

declare void @tower_print(i32, i64, i32) #1

define void @tower_strict_float_print(i64 %0, i32 %1) {
entry:
  %raw = alloca i64, align 8
  %width = alloca i32, align 4
  %text = alloca [32 x i8], align 1
  %length = alloca i32, align 4
  %"control value 32.0" = alloca i64, align 8
  %"control value 32.1" = alloca i32, align 4
  %"control value 32.2" = alloca ptr, align 4
  %"control value 32.3" = alloca i32, align 4
  %"control value 32.4" = alloca i32, align 4
  %"control value 32.5" = alloca ptr, align 4
  %"control value 32.6" = alloca i32, align 4
  %"control value 32.7" = alloca i64, align 8
  %"control value 32.8" = alloca i32, align 4
  %"control value 32.9" = alloca i32, align 4
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %width, align 1
  %2 = load i64, ptr %raw, align 1
  store i64 %2, ptr %"control value 32.0", align 1
  %3 = load i32, ptr %width, align 1
  store i32 %3, ptr %"control value 32.1", align 1
  %4 = getelementptr i8, ptr %text, i32 0
  store ptr %4, ptr %"control value 32.2", align 1
  %5 = load i64, ptr %"control value 32.0", align 1
  %6 = load i32, ptr %"control value 32.1", align 1
  %7 = load ptr, ptr %"control value 32.2", align 1
  %8 = call i32 @tower.fn.float_text(i64 %5, i32 %6, ptr %7)
  store i32 %8, ptr %"control value 32.3", align 1
  %9 = load i32, ptr %"control value 32.3", align 1
  store i32 %9, ptr %length, align 1
  store i32 256, ptr %"control value 32.4", align 1
  %10 = getelementptr i8, ptr %text, i32 0
  store ptr %10, ptr %"control value 32.5", align 1
  %11 = load ptr, ptr %"control value 32.5", align 1
  %12 = ptrtoint ptr %11 to i32
  store i32 %12, ptr %"control value 32.6", align 1
  %13 = load i32, ptr %"control value 32.6", align 1
  %14 = zext i32 %13 to i64
  store i64 %14, ptr %"control value 32.7", align 1
  %15 = load i32, ptr %length, align 1
  store i32 %15, ptr %"control value 32.8", align 1
  %16 = load i32, ptr %"control value 32.8", align 1
  %17 = zext i32 %16 to i64
  %18 = icmp ule i64 %17, 4294967295
  %19 = and i1 true, %18
  br i1 %19, label %valid, label %error

valid:                                            ; preds = %entry
  store i32 %16, ptr %"control value 32.9", align 1
  %20 = load i32, ptr %"control value 32.4", align 1
  %21 = load i64, ptr %"control value 32.7", align 1
  %22 = load i32, ptr %"control value 32.9", align 1
  call void @tower_print(i32 %20, i64 %21, i32 %22) #8
  ret void

error:                                            ; preds = %entry
  call void @tower_trap(ptr @71, i32 45688)
  unreachable
}

define i64 @tower_strict_float_binary(i64 %0, i64 %1, i32 %2, i32 %3) {
entry:
  %a = alloca i64, align 8
  %b = alloca i64, align 8
  %operation = alloca i32, align 4
  %width = alloca i32, align 4
  %"control value 33.0" = alloca i64, align 8
  %"control value 33.1" = alloca i64, align 8
  %"control value 33.2" = alloca i32, align 4
  %"control value 33.3" = alloca i32, align 4
  %"control value 33.4" = alloca i64, align 8
  store i64 %0, ptr %a, align 1
  store i64 %1, ptr %b, align 1
  store i32 %2, ptr %operation, align 1
  store i32 %3, ptr %width, align 1
  %4 = load i64, ptr %a, align 1
  store i64 %4, ptr %"control value 33.0", align 1
  %5 = load i64, ptr %b, align 1
  store i64 %5, ptr %"control value 33.1", align 1
  %6 = load i32, ptr %operation, align 1
  store i32 %6, ptr %"control value 33.2", align 1
  %7 = load i32, ptr %width, align 1
  store i32 %7, ptr %"control value 33.3", align 1
  %8 = load i64, ptr %"control value 33.0", align 1
  %9 = load i64, ptr %"control value 33.1", align 1
  %10 = load i32, ptr %"control value 33.2", align 1
  %11 = load i32, ptr %"control value 33.3", align 1
  %12 = call i64 @tower.fn.tower_float_binary(i64 %8, i64 %9, i32 %10, i32 %11)
  store i64 %12, ptr %"control value 33.4", align 1
  %13 = load i64, ptr %"control value 33.4", align 1
  ret i64 %13
}

define i64 @tower_strict_float_convert(i64 %0, i32 %1, i32 %2) {
entry:
  %raw = alloca i64, align 8
  %source_width = alloca i32, align 4
  %width = alloca i32, align 4
  %"control value 34.0" = alloca i64, align 8
  %"control value 34.1" = alloca i32, align 4
  %"control value 34.2" = alloca i32, align 4
  %"control value 34.3" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %source_width, align 1
  store i32 %2, ptr %width, align 1
  %3 = load i64, ptr %raw, align 1
  store i64 %3, ptr %"control value 34.0", align 1
  %4 = load i32, ptr %source_width, align 1
  store i32 %4, ptr %"control value 34.1", align 1
  %5 = load i32, ptr %width, align 1
  store i32 %5, ptr %"control value 34.2", align 1
  %6 = load i64, ptr %"control value 34.0", align 1
  %7 = load i32, ptr %"control value 34.1", align 1
  %8 = load i32, ptr %"control value 34.2", align 1
  %9 = call i64 @tower.fn.tower_float_convert(i64 %6, i32 %7, i32 %8)
  store i64 %9, ptr %"control value 34.3", align 1
  %10 = load i64, ptr %"control value 34.3", align 1
  ret i64 %10
}

define i64 @tower_strict_float_from_integer(i64 %0, i32 %1, i32 %2, i32 %3) {
entry:
  %raw = alloca i64, align 8
  %integer_width = alloca i32, align 4
  %signed = alloca i32, align 4
  %width = alloca i32, align 4
  %"control value 35.0" = alloca i64, align 8
  %"control value 35.1" = alloca i32, align 4
  %"control value 35.2" = alloca i32, align 4
  %"control value 35.3" = alloca i8, align 1
  %"control value 35.4" = alloca i32, align 4
  %"control value 35.5" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %integer_width, align 1
  store i32 %2, ptr %signed, align 1
  store i32 %3, ptr %width, align 1
  %4 = load i64, ptr %raw, align 1
  store i64 %4, ptr %"control value 35.0", align 1
  %5 = load i32, ptr %integer_width, align 1
  store i32 %5, ptr %"control value 35.1", align 1
  %6 = load i32, ptr %signed, align 1
  store i32 %6, ptr %"control value 35.2", align 1
  %7 = load i32, ptr %"control value 35.2", align 1
  %8 = icmp ne i32 %7, 0
  %9 = zext i1 %8 to i8
  store i8 %9, ptr %"control value 35.3", align 1
  %10 = load i32, ptr %width, align 1
  store i32 %10, ptr %"control value 35.4", align 1
  %11 = load i64, ptr %"control value 35.0", align 1
  %12 = load i32, ptr %"control value 35.1", align 1
  %13 = load i8, ptr %"control value 35.3", align 1
  %14 = load i32, ptr %"control value 35.4", align 1
  %15 = call i64 @tower.fn.tower_float_from_integer(i64 %11, i32 %12, i8 zeroext %13, i32 %14)
  store i64 %15, ptr %"control value 35.5", align 1
  %16 = load i64, ptr %"control value 35.5", align 1
  ret i64 %16
}

define i64 @tower_strict_float_to_integer(i64 %0, i32 %1, i32 %2, i32 %3) {
entry:
  %raw = alloca i64, align 8
  %width = alloca i32, align 4
  %integer_width = alloca i32, align 4
  %signed = alloca i32, align 4
  %ok = alloca i8, align 1
  %result = alloca i64, align 8
  %"control value 36.0" = alloca i64, align 8
  %"control value 36.1" = alloca i32, align 4
  %"control value 36.2" = alloca i32, align 4
  %"control value 36.3" = alloca i32, align 4
  %"control value 36.4" = alloca i8, align 1
  %"control value 36.5" = alloca ptr, align 4
  %"control value 36.6" = alloca i64, align 8
  %"control value 36.7" = alloca i8, align 1
  %"control value 36.8" = alloca i8, align 1
  %"control value 36.9" = alloca i64, align 8
  store i64 %0, ptr %raw, align 1
  store i32 %1, ptr %width, align 1
  store i32 %2, ptr %integer_width, align 1
  store i32 %3, ptr %signed, align 1
  %4 = load i64, ptr %raw, align 1
  store i64 %4, ptr %"control value 36.0", align 1
  %5 = load i32, ptr %width, align 1
  store i32 %5, ptr %"control value 36.1", align 1
  %6 = load i32, ptr %integer_width, align 1
  store i32 %6, ptr %"control value 36.2", align 1
  %7 = load i32, ptr %signed, align 1
  store i32 %7, ptr %"control value 36.3", align 1
  %8 = load i32, ptr %"control value 36.3", align 1
  %9 = icmp ne i32 %8, 0
  %10 = zext i1 %9 to i8
  store i8 %10, ptr %"control value 36.4", align 1
  store ptr %ok, ptr %"control value 36.5", align 1
  %11 = load i64, ptr %"control value 36.0", align 1
  %12 = load i32, ptr %"control value 36.1", align 1
  %13 = load i32, ptr %"control value 36.2", align 1
  %14 = load i8, ptr %"control value 36.4", align 1
  %15 = load ptr, ptr %"control value 36.5", align 1
  %16 = call i64 @tower.fn.tower_float_to_integer(i64 %11, i32 %12, i32 %13, i8 zeroext %14, ptr %15)
  store i64 %16, ptr %"control value 36.6", align 1
  %17 = load i64, ptr %"control value 36.6", align 1
  store i64 %17, ptr %result, align 1
  %18 = load i8, ptr %ok, align 1
  store i8 %18, ptr %"control value 36.7", align 1
  %19 = load i8, ptr %"control value 36.7", align 1
  %20 = icmp eq i8 0, %19
  %21 = zext i1 %20 to i8
  store i8 %21, ptr %"control value 36.8", align 1
  %22 = load i8, ptr %"control value 36.8", align 1
  %23 = icmp ne i8 %22, 0
  br i1 %23, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  call void @tower_trap(ptr @tower.string.8, i32 0)
  unreachable

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %24 = load i64, ptr %result, align 1
  store i64 %24, ptr %"control value 36.9", align 1
  %25 = load i64, ptr %"control value 36.9", align 1
  ret i64 %25
}

define internal zeroext i8 @tower.fn.guest_runtime_product(i32 %0, i32 %1) {
entry:
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %maximum = alloca i32, align 4
  %limit = alloca i32, align 4
  %"control value 37.0" = alloca ptr, align 4
  %"control value 37.1" = alloca i32, align 4
  %"control value 37.2" = alloca i32, align 4
  %"control value 37.3" = alloca i32, align 4
  %"control value 37.4" = alloca i8, align 1
  %"control value 37.5" = alloca i32, align 4
  %"control value 37.6" = alloca i32, align 4
  %"control value 37.7" = alloca i32, align 4
  %"control value 37.8" = alloca i32, align 4
  %"control value 37.9" = alloca i32, align 4
  %"control value 37.10" = alloca i8, align 1
  store i32 %0, ptr %count, align 1
  store i32 %1, ptr %size, align 1
  store i32 0, ptr %maximum, align 1
  store ptr %maximum, ptr %"control value 37.0", align 1
  %2 = load ptr, ptr %"control value 37.0", align 1
  %3 = load i32, ptr %2, align 1
  store i32 %3, ptr %"control value 37.1", align 1
  %4 = load i32, ptr %"control value 37.1", align 1
  %5 = sub i32 %4, 1
  store i32 %5, ptr %"control value 37.2", align 1
  %6 = load ptr, ptr %"control value 37.0", align 1
  %7 = load i32, ptr %"control value 37.2", align 1
  store i32 %7, ptr %6, align 1
  %8 = load i32, ptr %size, align 1
  store i32 %8, ptr %"control value 37.3", align 1
  %9 = load i32, ptr %"control value 37.3", align 1
  %10 = icmp ne i32 %9, 0
  %11 = zext i1 %10 to i8
  store i8 %11, ptr %"control value 37.4", align 1
  %12 = load i8, ptr %"control value 37.4", align 1
  %13 = icmp ne i8 %12, 0
  br i1 %13, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %14 = load i32, ptr %maximum, align 1
  store i32 %14, ptr %"control value 37.5", align 1
  %15 = load i32, ptr %size, align 1
  store i32 %15, ptr %"control value 37.6", align 1
  %16 = load i32, ptr %"control value 37.5", align 1
  %17 = load i32, ptr %"control value 37.6", align 1
  %18 = icmp ne i32 %17, 0
  br i1 %18, label %valid, label %error

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.end3, %if.else
  ret i8 1

valid:                                            ; preds = %if.body
  %19 = udiv i32 %16, %17
  store i32 %19, ptr %"control value 37.7", align 1
  %20 = load i32, ptr %"control value 37.7", align 1
  store i32 %20, ptr %limit, align 1
  %21 = load i32, ptr %count, align 1
  store i32 %21, ptr %"control value 37.8", align 1
  %22 = load i32, ptr %limit, align 1
  store i32 %22, ptr %"control value 37.9", align 1
  %23 = load i32, ptr %"control value 37.8", align 1
  %24 = load i32, ptr %"control value 37.9", align 1
  %25 = icmp ugt i32 %23, %24
  %26 = zext i1 %25 to i8
  store i8 %26, ptr %"control value 37.10", align 1
  %27 = load i8, ptr %"control value 37.10", align 1
  %28 = icmp ne i8 %27, 0
  br i1 %28, label %if.body1, label %if.else2

error:                                            ; preds = %if.body
  call void @tower_trap(ptr @72, i32 47134)
  unreachable

if.body1:                                         ; preds = %valid
  ret i8 0

if.else2:                                         ; preds = %valid
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  br label %if.end
}

define ptr @tower_allocate(i32 %0, i32 %1) {
entry:
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %bytes = alloca i32, align 4
  %"control value 38.0" = alloca i32, align 4
  %"control value 38.1" = alloca i32, align 4
  %"control value 38.2" = alloca i8, align 1
  %"control value 38.3" = alloca i8, align 1
  %"control value 38.4" = alloca i32, align 4
  %"control value 38.5" = alloca i32, align 4
  %"control value 38.6" = alloca i32, align 4
  %"control value 38.7" = alloca i32, align 4
  %"control value 38.8" = alloca ptr, align 4
  store i32 %0, ptr %count, align 1
  store i32 %1, ptr %size, align 1
  %2 = load i32, ptr %count, align 1
  store i32 %2, ptr %"control value 38.0", align 1
  %3 = load i32, ptr %size, align 1
  store i32 %3, ptr %"control value 38.1", align 1
  %4 = load i32, ptr %"control value 38.0", align 1
  %5 = load i32, ptr %"control value 38.1", align 1
  %6 = call zeroext i8 @tower.fn.guest_runtime_product(i32 %4, i32 %5)
  store i8 %6, ptr %"control value 38.2", align 1
  %7 = load i8, ptr %"control value 38.2", align 1
  %8 = icmp eq i8 0, %7
  %9 = zext i1 %8 to i8
  store i8 %9, ptr %"control value 38.3", align 1
  %10 = load i8, ptr %"control value 38.3", align 1
  %11 = icmp ne i8 %10, 0
  br i1 %11, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %12 = load i32, ptr %count, align 1
  store i32 %12, ptr %"control value 38.4", align 1
  %13 = load i32, ptr %size, align 1
  store i32 %13, ptr %"control value 38.5", align 1
  %14 = load i32, ptr %"control value 38.4", align 1
  %15 = load i32, ptr %"control value 38.5", align 1
  %16 = mul i32 %14, %15
  store i32 %16, ptr %"control value 38.6", align 1
  %17 = load i32, ptr %"control value 38.6", align 1
  store i32 %17, ptr %bytes, align 1
  %18 = load i32, ptr %bytes, align 1
  store i32 %18, ptr %"control value 38.7", align 1
  %19 = load i32, ptr %"control value 38.7", align 1
  %20 = call ptr @malloc(i32 %19) #9
  store ptr %20, ptr %"control value 38.8", align 1
  %21 = load ptr, ptr %"control value 38.8", align 1
  ret ptr %21
}

define ptr @tower_reallocate(ptr %0, i32 %1, i32 %2) {
entry:
  %pointer = alloca ptr, align 4
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %bytes = alloca i32, align 4
  %"control value 39.0" = alloca i32, align 4
  %"control value 39.1" = alloca i32, align 4
  %"control value 39.2" = alloca i8, align 1
  %"control value 39.3" = alloca i8, align 1
  %"control value 39.4" = alloca i32, align 4
  %"control value 39.5" = alloca i32, align 4
  %"control value 39.6" = alloca i32, align 4
  %"control value 39.7" = alloca ptr, align 4
  %"control value 39.8" = alloca i32, align 4
  %"control value 39.9" = alloca ptr, align 4
  store ptr %0, ptr %pointer, align 1
  store i32 %1, ptr %count, align 1
  store i32 %2, ptr %size, align 1
  %3 = load i32, ptr %count, align 1
  store i32 %3, ptr %"control value 39.0", align 1
  %4 = load i32, ptr %size, align 1
  store i32 %4, ptr %"control value 39.1", align 1
  %5 = load i32, ptr %"control value 39.0", align 1
  %6 = load i32, ptr %"control value 39.1", align 1
  %7 = call zeroext i8 @tower.fn.guest_runtime_product(i32 %5, i32 %6)
  store i8 %7, ptr %"control value 39.2", align 1
  %8 = load i8, ptr %"control value 39.2", align 1
  %9 = icmp eq i8 0, %8
  %10 = zext i1 %9 to i8
  store i8 %10, ptr %"control value 39.3", align 1
  %11 = load i8, ptr %"control value 39.3", align 1
  %12 = icmp ne i8 %11, 0
  br i1 %12, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %13 = load i32, ptr %count, align 1
  store i32 %13, ptr %"control value 39.4", align 1
  %14 = load i32, ptr %size, align 1
  store i32 %14, ptr %"control value 39.5", align 1
  %15 = load i32, ptr %"control value 39.4", align 1
  %16 = load i32, ptr %"control value 39.5", align 1
  %17 = mul i32 %15, %16
  store i32 %17, ptr %"control value 39.6", align 1
  %18 = load i32, ptr %"control value 39.6", align 1
  store i32 %18, ptr %bytes, align 1
  %19 = load ptr, ptr %pointer, align 1
  store ptr %19, ptr %"control value 39.7", align 1
  %20 = load i32, ptr %bytes, align 1
  store i32 %20, ptr %"control value 39.8", align 1
  %21 = load ptr, ptr %"control value 39.7", align 1
  %22 = load i32, ptr %"control value 39.8", align 1
  %23 = call ptr @realloc(ptr %21, i32 %22) #10
  store ptr %23, ptr %"control value 39.9", align 1
  %24 = load ptr, ptr %"control value 39.9", align 1
  ret ptr %24
}

define void @tower_deallocate(ptr %0) {
entry:
  %pointer = alloca ptr, align 4
  %"control value 40.0" = alloca ptr, align 4
  store ptr %0, ptr %pointer, align 1
  %1 = load ptr, ptr %pointer, align 1
  store ptr %1, ptr %"control value 40.0", align 1
  %2 = load ptr, ptr %"control value 40.0", align 1
  call void @free(ptr %2) #11
  ret void
}

define ptr @memcpy(ptr %0, ptr %1, i32 %2) {
entry:
  %destination = alloca ptr, align 4
  %source = alloca ptr, align 4
  %count = alloca i32, align 4
  %out = alloca ptr, align 4
  %input = alloca ptr, align 4
  %i = alloca i32, align 4
  %"control check 41.0" = alloca i8, align 1
  %"control value 41.0" = alloca ptr, align 4
  %"control value 41.1" = alloca ptr, align 4
  %"control value 41.2" = alloca ptr, align 4
  %"control value 41.3" = alloca ptr, align 4
  %"control value 41.4" = alloca i32, align 4
  %"control value 41.5" = alloca i32, align 4
  %"control value 41.6" = alloca i8, align 1
  %"control value 41.7" = alloca i8, align 1
  %"control value 41.8" = alloca ptr, align 4
  %"control value 41.9" = alloca i32, align 4
  %"control value 41.10" = alloca ptr, align 4
  %"control value 41.11" = alloca ptr, align 4
  %"control value 41.12" = alloca i32, align 4
  %"control value 41.13" = alloca i8, align 1
  %"control value 41.14" = alloca ptr, align 4
  %"control value 41.15" = alloca i32, align 4
  %"control value 41.16" = alloca i32, align 4
  %"control value 41.17" = alloca ptr, align 4
  store ptr %0, ptr %destination, align 1
  store ptr %1, ptr %source, align 1
  store i32 %2, ptr %count, align 1
  %3 = load ptr, ptr %destination, align 1
  store ptr %3, ptr %"control value 41.0", align 1
  %4 = load ptr, ptr %"control value 41.0", align 1
  store ptr %4, ptr %"control value 41.1", align 1
  %5 = load ptr, ptr %"control value 41.1", align 1
  store ptr %5, ptr %out, align 1
  %6 = load ptr, ptr %source, align 1
  store ptr %6, ptr %"control value 41.2", align 1
  %7 = load ptr, ptr %"control value 41.2", align 1
  store ptr %7, ptr %"control value 41.3", align 1
  %8 = load ptr, ptr %"control value 41.3", align 1
  store ptr %8, ptr %input, align 1
  store i32 0, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end, %entry
  %9 = load i32, ptr %i, align 1
  store i32 %9, ptr %"control value 41.4", align 1
  %10 = load i32, ptr %count, align 1
  store i32 %10, ptr %"control value 41.5", align 1
  %11 = load i32, ptr %"control value 41.4", align 1
  %12 = load i32, ptr %"control value 41.5", align 1
  %13 = icmp ult i32 %11, %12
  %14 = zext i1 %13 to i8
  store i8 %14, ptr %"control value 41.6", align 1
  %15 = load i8, ptr %"control value 41.6", align 1
  store i8 %15, ptr %"control check 41.0", align 1
  %16 = load i8, ptr %"control check 41.0", align 1
  store i8 %16, ptr %"control value 41.7", align 1
  %17 = load i8, ptr %"control value 41.7", align 1
  %18 = icmp ne i8 %17, 0
  br i1 %18, label %if.body, label %if.else

loop.end:                                         ; preds = %if.else
  %19 = load ptr, ptr %destination, align 1
  store ptr %19, ptr %"control value 41.17", align 1
  %20 = load ptr, ptr %"control value 41.17", align 1
  ret ptr %20

if.body:                                          ; preds = %loop
  %21 = load ptr, ptr %out, align 1
  store ptr %21, ptr %"control value 41.8", align 1
  %22 = load i32, ptr %i, align 1
  store i32 %22, ptr %"control value 41.9", align 1
  %23 = load ptr, ptr %"control value 41.8", align 1
  %24 = load i32, ptr %"control value 41.9", align 1
  %25 = mul i32 %24, 1
  %26 = getelementptr i8, ptr %23, i32 %25
  store ptr %26, ptr %"control value 41.10", align 1
  %27 = load ptr, ptr %input, align 1
  store ptr %27, ptr %"control value 41.11", align 1
  %28 = load i32, ptr %i, align 1
  store i32 %28, ptr %"control value 41.12", align 1
  %29 = load ptr, ptr %"control value 41.11", align 1
  %30 = load i32, ptr %"control value 41.12", align 1
  %31 = mul i32 %30, 1
  %32 = getelementptr i8, ptr %29, i32 %31
  %33 = load i8, ptr %32, align 1
  store i8 %33, ptr %"control value 41.13", align 1
  %34 = load ptr, ptr %"control value 41.10", align 1
  %35 = load i8, ptr %"control value 41.13", align 1
  store i8 %35, ptr %34, align 1
  store ptr %i, ptr %"control value 41.14", align 1
  %36 = load ptr, ptr %"control value 41.14", align 1
  %37 = load i32, ptr %36, align 1
  store i32 %37, ptr %"control value 41.15", align 1
  %38 = load i32, ptr %"control value 41.15", align 1
  %39 = add i32 %38, 1
  store i32 %39, ptr %"control value 41.16", align 1
  %40 = load ptr, ptr %"control value 41.14", align 1
  %41 = load i32, ptr %"control value 41.16", align 1
  store i32 %41, ptr %40, align 1
  br label %if.end

if.else:                                          ; preds = %loop
  br label %loop.end

if.end:                                           ; preds = %if.body
  br label %loop
}

define ptr @memmove(ptr %0, ptr %1, i32 %2) {
entry:
  %destination = alloca ptr, align 4
  %source = alloca ptr, align 4
  %count = alloca i32, align 4
  %out = alloca ptr, align 4
  %input = alloca ptr, align 4
  %i = alloca i32, align 4
  %"control check 42.0" = alloca i8, align 1
  %"control value 42.0" = alloca ptr, align 4
  %"control value 42.1" = alloca ptr, align 4
  %"control value 42.2" = alloca ptr, align 4
  %"control value 42.3" = alloca ptr, align 4
  %"control value 42.4" = alloca ptr, align 4
  %"control value 42.5" = alloca i32, align 4
  %"control value 42.6" = alloca ptr, align 4
  %"control value 42.7" = alloca i32, align 4
  %"control value 42.8" = alloca i8, align 1
  %"control value 42.9" = alloca ptr, align 4
  %"control value 42.10" = alloca ptr, align 4
  %"control value 42.11" = alloca i32, align 4
  %"control value 42.12" = alloca ptr, align 4
  %"control value 42.13" = alloca i32, align 4
  %"control value 42.14" = alloca i32, align 4
  %"control value 42.15" = alloca i8, align 1
  %"control value 42.16" = alloca i8, align 1
  %"control value 42.17" = alloca ptr, align 4
  %"control value 42.18" = alloca i32, align 4
  %"control value 42.19" = alloca i32, align 4
  %"control value 42.20" = alloca ptr, align 4
  %"control value 42.21" = alloca i32, align 4
  %"control value 42.22" = alloca ptr, align 4
  %"control value 42.23" = alloca ptr, align 4
  %"control value 42.24" = alloca i32, align 4
  %"control value 42.25" = alloca i8, align 1
  %"control value 42.26" = alloca ptr, align 4
  store ptr %0, ptr %destination, align 1
  store ptr %1, ptr %source, align 1
  store i32 %2, ptr %count, align 1
  %3 = load ptr, ptr %destination, align 1
  store ptr %3, ptr %"control value 42.0", align 1
  %4 = load ptr, ptr %"control value 42.0", align 1
  store ptr %4, ptr %"control value 42.1", align 1
  %5 = load ptr, ptr %"control value 42.1", align 1
  store ptr %5, ptr %out, align 1
  %6 = load ptr, ptr %source, align 1
  store ptr %6, ptr %"control value 42.2", align 1
  %7 = load ptr, ptr %"control value 42.2", align 1
  store ptr %7, ptr %"control value 42.3", align 1
  %8 = load ptr, ptr %"control value 42.3", align 1
  store ptr %8, ptr %input, align 1
  %9 = load ptr, ptr %out, align 1
  store ptr %9, ptr %"control value 42.4", align 1
  %10 = load ptr, ptr %"control value 42.4", align 1
  %11 = ptrtoint ptr %10 to i32
  store i32 %11, ptr %"control value 42.5", align 1
  %12 = load ptr, ptr %input, align 1
  store ptr %12, ptr %"control value 42.6", align 1
  %13 = load ptr, ptr %"control value 42.6", align 1
  %14 = ptrtoint ptr %13 to i32
  store i32 %14, ptr %"control value 42.7", align 1
  %15 = load i32, ptr %"control value 42.5", align 1
  %16 = load i32, ptr %"control value 42.7", align 1
  %17 = icmp ult i32 %15, %16
  %18 = zext i1 %17 to i8
  store i8 %18, ptr %"control value 42.8", align 1
  %19 = load i8, ptr %"control value 42.8", align 1
  %20 = icmp ne i8 %19, 0
  br i1 %20, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %21 = load ptr, ptr %destination, align 1
  store ptr %21, ptr %"control value 42.9", align 1
  %22 = load ptr, ptr %source, align 1
  store ptr %22, ptr %"control value 42.10", align 1
  %23 = load i32, ptr %count, align 1
  store i32 %23, ptr %"control value 42.11", align 1
  %24 = load ptr, ptr %"control value 42.9", align 1
  %25 = load ptr, ptr %"control value 42.10", align 1
  %26 = load i32, ptr %"control value 42.11", align 1
  %27 = call ptr @memcpy(ptr %24, ptr %25, i32 %26) #12
  store ptr %27, ptr %"control value 42.12", align 1
  %28 = load ptr, ptr %"control value 42.12", align 1
  ret ptr %28

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %29 = load i32, ptr %count, align 1
  store i32 %29, ptr %"control value 42.13", align 1
  %30 = load i32, ptr %"control value 42.13", align 1
  store i32 %30, ptr %i, align 1
  br label %loop

loop:                                             ; preds = %if.end3, %if.end
  %31 = load i32, ptr %i, align 1
  store i32 %31, ptr %"control value 42.14", align 1
  %32 = load i32, ptr %"control value 42.14", align 1
  %33 = icmp ne i32 %32, 0
  %34 = zext i1 %33 to i8
  store i8 %34, ptr %"control value 42.15", align 1
  %35 = load i8, ptr %"control value 42.15", align 1
  store i8 %35, ptr %"control check 42.0", align 1
  %36 = load i8, ptr %"control check 42.0", align 1
  store i8 %36, ptr %"control value 42.16", align 1
  %37 = load i8, ptr %"control value 42.16", align 1
  %38 = icmp ne i8 %37, 0
  br i1 %38, label %if.body1, label %if.else2

loop.end:                                         ; preds = %if.else2
  %39 = load ptr, ptr %destination, align 1
  store ptr %39, ptr %"control value 42.26", align 1
  %40 = load ptr, ptr %"control value 42.26", align 1
  ret ptr %40

if.body1:                                         ; preds = %loop
  store ptr %i, ptr %"control value 42.17", align 1
  %41 = load ptr, ptr %"control value 42.17", align 1
  %42 = load i32, ptr %41, align 1
  store i32 %42, ptr %"control value 42.18", align 1
  %43 = load i32, ptr %"control value 42.18", align 1
  %44 = sub i32 %43, 1
  store i32 %44, ptr %"control value 42.19", align 1
  %45 = load ptr, ptr %"control value 42.17", align 1
  %46 = load i32, ptr %"control value 42.19", align 1
  store i32 %46, ptr %45, align 1
  %47 = load ptr, ptr %out, align 1
  store ptr %47, ptr %"control value 42.20", align 1
  %48 = load i32, ptr %i, align 1
  store i32 %48, ptr %"control value 42.21", align 1
  %49 = load ptr, ptr %"control value 42.20", align 1
  %50 = load i32, ptr %"control value 42.21", align 1
  %51 = mul i32 %50, 1
  %52 = getelementptr i8, ptr %49, i32 %51
  store ptr %52, ptr %"control value 42.22", align 1
  %53 = load ptr, ptr %input, align 1
  store ptr %53, ptr %"control value 42.23", align 1
  %54 = load i32, ptr %i, align 1
  store i32 %54, ptr %"control value 42.24", align 1
  %55 = load ptr, ptr %"control value 42.23", align 1
  %56 = load i32, ptr %"control value 42.24", align 1
  %57 = mul i32 %56, 1
  %58 = getelementptr i8, ptr %55, i32 %57
  %59 = load i8, ptr %58, align 1
  store i8 %59, ptr %"control value 42.25", align 1
  %60 = load ptr, ptr %"control value 42.22", align 1
  %61 = load i8, ptr %"control value 42.25", align 1
  store i8 %61, ptr %60, align 1
  br label %if.end3

if.else2:                                         ; preds = %loop
  br label %loop.end

if.end3:                                          ; preds = %if.body1
  br label %loop
}

define ptr @memset(ptr %0, i32 %1, i32 %2) {
entry:
  %destination = alloca ptr, align 4
  %value = alloca i32, align 4
  %count = alloca i32, align 4
  %out = alloca ptr, align 4
  %low = alloca i32, align 4
  %byte = alloca i8, align 1
  %i = alloca i32, align 4
  %"control check 43.0" = alloca i8, align 1
  %"control value 43.0" = alloca ptr, align 4
  %"control value 43.1" = alloca ptr, align 4
  %"control value 43.2" = alloca i32, align 4
  %"control value 43.3" = alloca i32, align 4
  %"control value 43.4" = alloca i32, align 4
  %"control value 43.5" = alloca i32, align 4
  %"control value 43.6" = alloca i8, align 1
  %"control value 43.7" = alloca i32, align 4
  %"control value 43.8" = alloca i32, align 4
  %"control value 43.9" = alloca i8, align 1
  %"control value 43.10" = alloca i8, align 1
  %"control value 43.11" = alloca ptr, align 4
  %"control value 43.12" = alloca i32, align 4
  %"control value 43.13" = alloca ptr, align 4
  %"control value 43.14" = alloca i8, align 1
  %"control value 43.15" = alloca ptr, align 4
  %"control value 43.16" = alloca i32, align 4
  %"control value 43.17" = alloca i32, align 4
  %"control value 43.18" = alloca ptr, align 4
  store ptr %0, ptr %destination, align 1
  store i32 %1, ptr %value, align 1
  store i32 %2, ptr %count, align 1
  %3 = load ptr, ptr %destination, align 1
  store ptr %3, ptr %"control value 43.0", align 1
  %4 = load ptr, ptr %"control value 43.0", align 1
  store ptr %4, ptr %"control value 43.1", align 1
  %5 = load ptr, ptr %"control value 43.1", align 1
  store ptr %5, ptr %out, align 1
  %6 = load i32, ptr %value, align 1
  store i32 %6, ptr %"control value 43.2", align 1
  %7 = load i32, ptr %"control value 43.2", align 1
  store i32 %7, ptr %"control value 43.3", align 1
  %8 = load i32, ptr %"control value 43.3", align 1
  %9 = and i32 %8, 255
  store i32 %9, ptr %"control value 43.4", align 1
  %10 = load i32, ptr %"control value 43.4", align 1
  store i32 %10, ptr %low, align 1
  %11 = load i32, ptr %low, align 1
  store i32 %11, ptr %"control value 43.5", align 1
  %12 = load i32, ptr %"control value 43.5", align 1
  %13 = zext i32 %12 to i64
  %14 = icmp ule i64 %13, 255
  %15 = and i1 true, %14
  br i1 %15, label %valid, label %error

valid:                                            ; preds = %entry
  %16 = trunc i32 %12 to i8
  store i8 %16, ptr %"control value 43.6", align 1
  %17 = load i8, ptr %"control value 43.6", align 1
  store i8 %17, ptr %byte, align 1
  store i32 0, ptr %i, align 1
  br label %loop

error:                                            ; preds = %entry
  call void @tower_trap(ptr @73, i32 48726)
  unreachable

loop:                                             ; preds = %if.end, %valid
  %18 = load i32, ptr %i, align 1
  store i32 %18, ptr %"control value 43.7", align 1
  %19 = load i32, ptr %count, align 1
  store i32 %19, ptr %"control value 43.8", align 1
  %20 = load i32, ptr %"control value 43.7", align 1
  %21 = load i32, ptr %"control value 43.8", align 1
  %22 = icmp ult i32 %20, %21
  %23 = zext i1 %22 to i8
  store i8 %23, ptr %"control value 43.9", align 1
  %24 = load i8, ptr %"control value 43.9", align 1
  store i8 %24, ptr %"control check 43.0", align 1
  %25 = load i8, ptr %"control check 43.0", align 1
  store i8 %25, ptr %"control value 43.10", align 1
  %26 = load i8, ptr %"control value 43.10", align 1
  %27 = icmp ne i8 %26, 0
  br i1 %27, label %if.body, label %if.else

loop.end:                                         ; preds = %if.else
  %28 = load ptr, ptr %destination, align 1
  store ptr %28, ptr %"control value 43.18", align 1
  %29 = load ptr, ptr %"control value 43.18", align 1
  ret ptr %29

if.body:                                          ; preds = %loop
  %30 = load ptr, ptr %out, align 1
  store ptr %30, ptr %"control value 43.11", align 1
  %31 = load i32, ptr %i, align 1
  store i32 %31, ptr %"control value 43.12", align 1
  %32 = load ptr, ptr %"control value 43.11", align 1
  %33 = load i32, ptr %"control value 43.12", align 1
  %34 = mul i32 %33, 1
  %35 = getelementptr i8, ptr %32, i32 %34
  store ptr %35, ptr %"control value 43.13", align 1
  %36 = load i8, ptr %byte, align 1
  store i8 %36, ptr %"control value 43.14", align 1
  %37 = load ptr, ptr %"control value 43.13", align 1
  %38 = load i8, ptr %"control value 43.14", align 1
  store i8 %38, ptr %37, align 1
  store ptr %i, ptr %"control value 43.15", align 1
  %39 = load ptr, ptr %"control value 43.15", align 1
  %40 = load i32, ptr %39, align 1
  store i32 %40, ptr %"control value 43.16", align 1
  %41 = load i32, ptr %"control value 43.16", align 1
  %42 = add i32 %41, 1
  store i32 %42, ptr %"control value 43.17", align 1
  %43 = load ptr, ptr %"control value 43.15", align 1
  %44 = load i32, ptr %"control value 43.17", align 1
  store i32 %44, ptr %43, align 1
  br label %if.end

if.else:                                          ; preds = %loop
  br label %loop.end

if.end:                                           ; preds = %if.body
  br label %loop
}

define zeroext i8 @guest_heap_init(ptr %0, ptr %1, ptr %2) {
entry:
  %heap = alloca ptr, align 4
  %begin = alloca ptr, align 4
  %end = alloca ptr, align 4
  %first = alloca i32, align 4
  %limit = alloca i32, align 4
  %invalid = alloca i8, align 1
  %aligned = alloca i32, align 4
  %"control value 44.0" = alloca ptr, align 4
  %"control value 44.1" = alloca i32, align 4
  %"control value 44.2" = alloca ptr, align 4
  %"control value 44.3" = alloca i32, align 4
  %"control value 44.4" = alloca ptr, align 4
  %"control value 44.5" = alloca i32, align 4
  %"control value 44.6" = alloca i32, align 4
  %"control value 44.7" = alloca i8, align 1
  %"control value 44.8" = alloca i8, align 1
  %"control value 44.9" = alloca i32, align 4
  %"control value 44.10" = alloca i32, align 4
  %"control value 44.11" = alloca ptr, align 4
  %"control value 44.12" = alloca i32, align 4
  %"control value 44.13" = alloca i32, align 4
  %"control value 44.14" = alloca i8, align 1
  %"control value 44.15" = alloca i8, align 1
  %"control value 44.16" = alloca ptr, align 4
  %"control value 44.17" = alloca i32, align 4
  %"control value 44.18" = alloca i32, align 4
  %"control value 44.19" = alloca ptr, align 4
  %"control value 44.20" = alloca i32, align 4
  %"control value 44.21" = alloca i32, align 4
  %"control value 44.22" = alloca ptr, align 4
  %"control value 44.23" = alloca i32, align 4
  %"control value 44.24" = alloca i32, align 4
  %"control value 44.25" = alloca i8, align 1
  %"control value 44.26" = alloca i8, align 1
  %"control value 44.27" = alloca ptr, align 4
  %"control value 44.28" = alloca ptr, align 4
  %"control value 44.29" = alloca i32, align 4
  %"control value 44.30" = alloca ptr, align 4
  %"control value 44.31" = alloca ptr, align 4
  %"control value 44.32" = alloca i32, align 4
  store ptr %0, ptr %heap, align 1
  store ptr %1, ptr %begin, align 1
  store ptr %2, ptr %end, align 1
  %3 = load ptr, ptr %heap, align 1
  store ptr %3, ptr %"control value 44.0", align 1
  store i32 12, ptr %"control value 44.1", align 1
  %4 = load ptr, ptr %"control value 44.0", align 1
  %5 = load i32, ptr %"control value 44.1", align 1
  call void @llvm.memset.p0.i32(ptr align 1 %4, i8 0, i32 %5, i1 false)
  %6 = load ptr, ptr %begin, align 1
  store ptr %6, ptr %"control value 44.2", align 1
  %7 = load ptr, ptr %"control value 44.2", align 1
  %8 = ptrtoint ptr %7 to i32
  store i32 %8, ptr %"control value 44.3", align 1
  %9 = load i32, ptr %"control value 44.3", align 1
  store i32 %9, ptr %first, align 1
  %10 = load ptr, ptr %end, align 1
  store ptr %10, ptr %"control value 44.4", align 1
  %11 = load ptr, ptr %"control value 44.4", align 1
  %12 = ptrtoint ptr %11 to i32
  store i32 %12, ptr %"control value 44.5", align 1
  %13 = load i32, ptr %"control value 44.5", align 1
  store i32 %13, ptr %limit, align 1
  %14 = load i32, ptr %first, align 1
  store i32 %14, ptr %"control value 44.6", align 1
  %15 = load i32, ptr %"control value 44.6", align 1
  %16 = icmp eq i32 %15, 0
  %17 = zext i1 %16 to i8
  store i8 %17, ptr %"control value 44.7", align 1
  %18 = load i8, ptr %"control value 44.7", align 1
  store i8 %18, ptr %invalid, align 1
  %19 = load i8, ptr %invalid, align 1
  store i8 %19, ptr %"control value 44.8", align 1
  %20 = load i8, ptr %"control value 44.8", align 1
  %21 = icmp ne i8 %20, 0
  br i1 %21, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret i8 0

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %22 = load i32, ptr %first, align 1
  store i32 %22, ptr %"control value 44.9", align 1
  %23 = load i32, ptr %"control value 44.9", align 1
  %24 = add i32 %23, 15
  store i32 %24, ptr %"control value 44.10", align 1
  %25 = load i32, ptr %"control value 44.10", align 1
  store i32 %25, ptr %aligned, align 1
  store ptr %invalid, ptr %"control value 44.11", align 1
  %26 = load i32, ptr %aligned, align 1
  store i32 %26, ptr %"control value 44.12", align 1
  %27 = load i32, ptr %first, align 1
  store i32 %27, ptr %"control value 44.13", align 1
  %28 = load i32, ptr %"control value 44.12", align 1
  %29 = load i32, ptr %"control value 44.13", align 1
  %30 = icmp ult i32 %28, %29
  %31 = zext i1 %30 to i8
  store i8 %31, ptr %"control value 44.14", align 1
  %32 = load ptr, ptr %"control value 44.11", align 1
  %33 = load i8, ptr %"control value 44.14", align 1
  store i8 %33, ptr %32, align 1
  %34 = load i8, ptr %invalid, align 1
  store i8 %34, ptr %"control value 44.15", align 1
  %35 = load i8, ptr %"control value 44.15", align 1
  %36 = icmp ne i8 %35, 0
  br i1 %36, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  ret i8 0

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  store ptr %aligned, ptr %"control value 44.16", align 1
  %37 = load i32, ptr %aligned, align 1
  store i32 %37, ptr %"control value 44.17", align 1
  %38 = load i32, ptr %"control value 44.17", align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %if.end3
  %39 = udiv i32 %38, 16
  store i32 %39, ptr %"control value 44.18", align 1
  %40 = load ptr, ptr %"control value 44.16", align 1
  %41 = load i32, ptr %"control value 44.18", align 1
  store i32 %41, ptr %40, align 1
  store ptr %aligned, ptr %"control value 44.19", align 1
  %42 = load i32, ptr %aligned, align 1
  store i32 %42, ptr %"control value 44.20", align 1
  %43 = load i32, ptr %"control value 44.20", align 1
  %44 = mul i32 %43, 16
  store i32 %44, ptr %"control value 44.21", align 1
  %45 = load ptr, ptr %"control value 44.19", align 1
  %46 = load i32, ptr %"control value 44.21", align 1
  store i32 %46, ptr %45, align 1
  store ptr %invalid, ptr %"control value 44.22", align 1
  %47 = load i32, ptr %aligned, align 1
  store i32 %47, ptr %"control value 44.23", align 1
  %48 = load i32, ptr %limit, align 1
  store i32 %48, ptr %"control value 44.24", align 1
  %49 = load i32, ptr %"control value 44.23", align 1
  %50 = load i32, ptr %"control value 44.24", align 1
  %51 = icmp ugt i32 %49, %50
  %52 = zext i1 %51 to i8
  store i8 %52, ptr %"control value 44.25", align 1
  %53 = load ptr, ptr %"control value 44.22", align 1
  %54 = load i8, ptr %"control value 44.25", align 1
  store i8 %54, ptr %53, align 1
  %55 = load i8, ptr %invalid, align 1
  store i8 %55, ptr %"control value 44.26", align 1
  %56 = load i8, ptr %"control value 44.26", align 1
  %57 = icmp ne i8 %56, 0
  br i1 %57, label %if.body4, label %if.else5

error:                                            ; preds = %if.end3
  call void @tower_trap(ptr @74, i32 49527)
  unreachable

if.body4:                                         ; preds = %valid
  ret i8 0

if.else5:                                         ; preds = %valid
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %58 = load ptr, ptr %heap, align 1
  store ptr %58, ptr %"control value 44.27", align 1
  %59 = load ptr, ptr %"control value 44.27", align 1
  %60 = getelementptr i8, ptr %59, i32 4
  store ptr %60, ptr %"control value 44.28", align 1
  %61 = load i32, ptr %aligned, align 1
  store i32 %61, ptr %"control value 44.29", align 1
  %62 = load ptr, ptr %"control value 44.28", align 1
  %63 = load i32, ptr %"control value 44.29", align 1
  store i32 %63, ptr %62, align 1
  %64 = load ptr, ptr %heap, align 1
  store ptr %64, ptr %"control value 44.30", align 1
  %65 = load ptr, ptr %"control value 44.30", align 1
  %66 = getelementptr i8, ptr %65, i32 8
  store ptr %66, ptr %"control value 44.31", align 1
  %67 = load i32, ptr %limit, align 1
  store i32 %67, ptr %"control value 44.32", align 1
  %68 = load ptr, ptr %"control value 44.31", align 1
  %69 = load i32, ptr %"control value 44.32", align 1
  store i32 %69, ptr %68, align 1
  ret i8 1
}

define zeroext i8 @guest_heap_extend(ptr %0, ptr %1) {
entry:
  %heap = alloca ptr, align 4
  %end = alloca ptr, align 4
  %limit = alloca i32, align 4
  %"control value 45.0" = alloca ptr, align 4
  %"control value 45.1" = alloca i32, align 4
  %"control value 45.2" = alloca i32, align 4
  %"control value 45.3" = alloca ptr, align 4
  %"control value 45.4" = alloca i32, align 4
  %"control value 45.5" = alloca i8, align 1
  %"control value 45.6" = alloca ptr, align 4
  %"control value 45.7" = alloca ptr, align 4
  %"control value 45.8" = alloca i32, align 4
  store ptr %0, ptr %heap, align 1
  store ptr %1, ptr %end, align 1
  %2 = load ptr, ptr %end, align 1
  store ptr %2, ptr %"control value 45.0", align 1
  %3 = load ptr, ptr %"control value 45.0", align 1
  %4 = ptrtoint ptr %3 to i32
  store i32 %4, ptr %"control value 45.1", align 1
  %5 = load i32, ptr %"control value 45.1", align 1
  store i32 %5, ptr %limit, align 1
  %6 = load i32, ptr %limit, align 1
  store i32 %6, ptr %"control value 45.2", align 1
  %7 = load ptr, ptr %heap, align 1
  store ptr %7, ptr %"control value 45.3", align 1
  %8 = load ptr, ptr %"control value 45.3", align 1
  %9 = getelementptr i8, ptr %8, i32 8
  %10 = load i32, ptr %9, align 1
  store i32 %10, ptr %"control value 45.4", align 1
  %11 = load i32, ptr %"control value 45.2", align 1
  %12 = load i32, ptr %"control value 45.4", align 1
  %13 = icmp ult i32 %11, %12
  %14 = zext i1 %13 to i8
  store i8 %14, ptr %"control value 45.5", align 1
  %15 = load i8, ptr %"control value 45.5", align 1
  %16 = icmp ne i8 %15, 0
  br i1 %16, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret i8 0

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %17 = load ptr, ptr %heap, align 1
  store ptr %17, ptr %"control value 45.6", align 1
  %18 = load ptr, ptr %"control value 45.6", align 1
  %19 = getelementptr i8, ptr %18, i32 8
  store ptr %19, ptr %"control value 45.7", align 1
  %20 = load i32, ptr %limit, align 1
  store i32 %20, ptr %"control value 45.8", align 1
  %21 = load ptr, ptr %"control value 45.7", align 1
  %22 = load i32, ptr %"control value 45.8", align 1
  store i32 %22, ptr %21, align 1
  ret i8 1
}

define internal i32 @tower.fn.guest_heap_request_size(i32 %0, i32 %1) {
entry:
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %maximum = alloca i32, align 4
  %limit = alloca i32, align 4
  %overflow = alloca i8, align 1
  %bytes = alloca i32, align 4
  %limit1 = alloca i32, align 4
  %overflow2 = alloca i8, align 1
  %"control value 46.0" = alloca ptr, align 4
  %"control value 46.1" = alloca i32, align 4
  %"control value 46.2" = alloca i32, align 4
  %"control value 46.3" = alloca i32, align 4
  %"control value 46.4" = alloca i8, align 1
  %"control value 46.5" = alloca i32, align 4
  %"control value 46.6" = alloca i32, align 4
  %"control value 46.7" = alloca i32, align 4
  %"control value 46.8" = alloca i32, align 4
  %"control value 46.9" = alloca i32, align 4
  %"control value 46.10" = alloca i8, align 1
  %"control value 46.11" = alloca i8, align 1
  %"control value 46.12" = alloca i32, align 4
  %"control value 46.13" = alloca i32, align 4
  %"control value 46.14" = alloca i32, align 4
  %"control value 46.15" = alloca i32, align 4
  %"control value 46.16" = alloca i32, align 4
  %"control value 46.17" = alloca i32, align 4
  %"control value 46.18" = alloca i32, align 4
  %"control value 46.19" = alloca i8, align 1
  %"control value 46.20" = alloca i8, align 1
  %"control value 46.21" = alloca ptr, align 4
  %"control value 46.22" = alloca i32, align 4
  %"control value 46.23" = alloca i32, align 4
  %"control value 46.24" = alloca ptr, align 4
  %"control value 46.25" = alloca i32, align 4
  %"control value 46.26" = alloca i32, align 4
  %"control value 46.27" = alloca ptr, align 4
  %"control value 46.28" = alloca i32, align 4
  %"control value 46.29" = alloca i32, align 4
  %"control value 46.30" = alloca i32, align 4
  %"control value 46.31" = alloca i8, align 1
  %"control value 46.32" = alloca ptr, align 4
  %"control value 46.33" = alloca i32, align 4
  store i32 %0, ptr %count, align 1
  store i32 %1, ptr %size, align 1
  store i32 0, ptr %maximum, align 1
  store ptr %maximum, ptr %"control value 46.0", align 1
  %2 = load ptr, ptr %"control value 46.0", align 1
  %3 = load i32, ptr %2, align 1
  store i32 %3, ptr %"control value 46.1", align 1
  %4 = load i32, ptr %"control value 46.1", align 1
  %5 = sub i32 %4, 1
  store i32 %5, ptr %"control value 46.2", align 1
  %6 = load ptr, ptr %"control value 46.0", align 1
  %7 = load i32, ptr %"control value 46.2", align 1
  store i32 %7, ptr %6, align 1
  %8 = load i32, ptr %size, align 1
  store i32 %8, ptr %"control value 46.3", align 1
  %9 = load i32, ptr %"control value 46.3", align 1
  %10 = icmp ne i32 %9, 0
  %11 = zext i1 %10 to i8
  store i8 %11, ptr %"control value 46.4", align 1
  %12 = load i8, ptr %"control value 46.4", align 1
  %13 = icmp ne i8 %12, 0
  br i1 %13, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %14 = load i32, ptr %maximum, align 1
  store i32 %14, ptr %"control value 46.5", align 1
  %15 = load i32, ptr %size, align 1
  store i32 %15, ptr %"control value 46.6", align 1
  %16 = load i32, ptr %"control value 46.5", align 1
  %17 = load i32, ptr %"control value 46.6", align 1
  %18 = icmp ne i32 %17, 0
  br i1 %18, label %valid, label %error

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.end5, %if.else
  %19 = load i32, ptr %count, align 1
  store i32 %19, ptr %"control value 46.12", align 1
  %20 = load i32, ptr %size, align 1
  store i32 %20, ptr %"control value 46.13", align 1
  %21 = load i32, ptr %"control value 46.12", align 1
  %22 = load i32, ptr %"control value 46.13", align 1
  %23 = mul i32 %21, %22
  store i32 %23, ptr %"control value 46.14", align 1
  %24 = load i32, ptr %"control value 46.14", align 1
  store i32 %24, ptr %bytes, align 1
  %25 = load i32, ptr %maximum, align 1
  store i32 %25, ptr %"control value 46.15", align 1
  %26 = load i32, ptr %"control value 46.15", align 1
  %27 = sub i32 %26, 15
  store i32 %27, ptr %"control value 46.16", align 1
  %28 = load i32, ptr %"control value 46.16", align 1
  store i32 %28, ptr %limit1, align 1
  %29 = load i32, ptr %bytes, align 1
  store i32 %29, ptr %"control value 46.17", align 1
  %30 = load i32, ptr %limit1, align 1
  store i32 %30, ptr %"control value 46.18", align 1
  %31 = load i32, ptr %"control value 46.17", align 1
  %32 = load i32, ptr %"control value 46.18", align 1
  %33 = icmp ugt i32 %31, %32
  %34 = zext i1 %33 to i8
  store i8 %34, ptr %"control value 46.19", align 1
  %35 = load i8, ptr %"control value 46.19", align 1
  store i8 %35, ptr %overflow2, align 1
  %36 = load i8, ptr %overflow2, align 1
  store i8 %36, ptr %"control value 46.20", align 1
  %37 = load i8, ptr %"control value 46.20", align 1
  %38 = icmp ne i8 %37, 0
  br i1 %38, label %if.body6, label %if.else7

valid:                                            ; preds = %if.body
  %39 = udiv i32 %16, %17
  store i32 %39, ptr %"control value 46.7", align 1
  %40 = load i32, ptr %"control value 46.7", align 1
  store i32 %40, ptr %limit, align 1
  %41 = load i32, ptr %count, align 1
  store i32 %41, ptr %"control value 46.8", align 1
  %42 = load i32, ptr %limit, align 1
  store i32 %42, ptr %"control value 46.9", align 1
  %43 = load i32, ptr %"control value 46.8", align 1
  %44 = load i32, ptr %"control value 46.9", align 1
  %45 = icmp ugt i32 %43, %44
  %46 = zext i1 %45 to i8
  store i8 %46, ptr %"control value 46.10", align 1
  %47 = load i8, ptr %"control value 46.10", align 1
  store i8 %47, ptr %overflow, align 1
  %48 = load i8, ptr %overflow, align 1
  store i8 %48, ptr %"control value 46.11", align 1
  %49 = load i8, ptr %"control value 46.11", align 1
  %50 = icmp ne i8 %49, 0
  br i1 %50, label %if.body3, label %if.else4

error:                                            ; preds = %if.body
  call void @tower_trap(ptr @75, i32 50564)
  unreachable

if.body3:                                         ; preds = %valid
  ret i32 0

if.else4:                                         ; preds = %valid
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  br label %if.end

if.body6:                                         ; preds = %if.end
  ret i32 0

if.else7:                                         ; preds = %if.end
  br label %if.end8

if.end8:                                          ; preds = %if.else7
  store ptr %bytes, ptr %"control value 46.21", align 1
  %51 = load i32, ptr %bytes, align 1
  store i32 %51, ptr %"control value 46.22", align 1
  %52 = load i32, ptr %"control value 46.22", align 1
  %53 = add i32 %52, 15
  store i32 %53, ptr %"control value 46.23", align 1
  %54 = load ptr, ptr %"control value 46.21", align 1
  %55 = load i32, ptr %"control value 46.23", align 1
  store i32 %55, ptr %54, align 1
  store ptr %bytes, ptr %"control value 46.24", align 1
  %56 = load i32, ptr %bytes, align 1
  store i32 %56, ptr %"control value 46.25", align 1
  %57 = load i32, ptr %"control value 46.25", align 1
  br i1 true, label %valid9, label %error10

valid9:                                           ; preds = %if.end8
  %58 = udiv i32 %57, 16
  store i32 %58, ptr %"control value 46.26", align 1
  %59 = load ptr, ptr %"control value 46.24", align 1
  %60 = load i32, ptr %"control value 46.26", align 1
  store i32 %60, ptr %59, align 1
  store ptr %bytes, ptr %"control value 46.27", align 1
  %61 = load i32, ptr %bytes, align 1
  store i32 %61, ptr %"control value 46.28", align 1
  %62 = load i32, ptr %"control value 46.28", align 1
  %63 = mul i32 %62, 16
  store i32 %63, ptr %"control value 46.29", align 1
  %64 = load ptr, ptr %"control value 46.27", align 1
  %65 = load i32, ptr %"control value 46.29", align 1
  store i32 %65, ptr %64, align 1
  %66 = load i32, ptr %bytes, align 1
  store i32 %66, ptr %"control value 46.30", align 1
  %67 = load i32, ptr %"control value 46.30", align 1
  %68 = icmp eq i32 %67, 0
  %69 = zext i1 %68 to i8
  store i8 %69, ptr %"control value 46.31", align 1
  %70 = load i8, ptr %"control value 46.31", align 1
  %71 = icmp ne i8 %70, 0
  br i1 %71, label %if.body11, label %if.else12

error10:                                          ; preds = %if.end8
  call void @tower_trap(ptr @76, i32 50502)
  unreachable

if.body11:                                        ; preds = %valid9
  store ptr %bytes, ptr %"control value 46.32", align 1
  %72 = load ptr, ptr %"control value 46.32", align 1
  store i32 16, ptr %72, align 1
  br label %if.end13

if.else12:                                        ; preds = %valid9
  br label %if.end13

if.end13:                                         ; preds = %if.else12, %if.body11
  %73 = load i32, ptr %bytes, align 1
  store i32 %73, ptr %"control value 46.33", align 1
  %74 = load i32, ptr %"control value 46.33", align 1
  ret i32 %74
}

define ptr @guest_heap_allocate(ptr %0, i32 %1, i32 %2) {
entry:
  %heap = alloca ptr, align 4
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %bytes = alloca i32, align 4
  %link = alloca ptr, align 4
  %block = alloca ptr, align 4
  %spare = alloca i32, align 4
  %data = alloca ptr, align 4
  %remainder = alloca ptr, align 4
  %result = alloca ptr, align 4
  %remaining = alloca i32, align 4
  %block1 = alloca ptr, align 4
  %result2 = alloca ptr, align 4
  %"control value 47.0" = alloca i32, align 4
  %"control value 47.1" = alloca i32, align 4
  %"control value 47.2" = alloca i32, align 4
  %"control value 47.3" = alloca i32, align 4
  %"control value 47.4" = alloca i8, align 1
  %"control value 47.6" = alloca ptr, align 4
  %"control value 47.7" = alloca ptr, align 4
  %"control value 47.8" = alloca ptr, align 4
  %"control value 47.9" = alloca ptr, align 4
  %"control value 47.10" = alloca ptr, align 4
  %"control value 47.11" = alloca i8, align 1
  %"control value 47.12" = alloca ptr, align 4
  %"control value 47.13" = alloca i32, align 4
  %"control value 47.14" = alloca i32, align 4
  %"control value 47.15" = alloca i8, align 1
  %"control value 47.16" = alloca ptr, align 4
  %"control value 47.17" = alloca i32, align 4
  %"control value 47.18" = alloca i32, align 4
  %"control value 47.19" = alloca i32, align 4
  %"control value 47.22" = alloca i32, align 4
  %"control value 47.23" = alloca i32, align 4
  %"control value 47.24" = alloca i8, align 1
  %"control value 47.25" = alloca ptr, align 4
  %"control value 47.26" = alloca ptr, align 4
  %"control value 47.27" = alloca ptr, align 4
  %"control value 47.28" = alloca ptr, align 4
  %"control value 47.29" = alloca i32, align 4
  %"control value 47.30" = alloca ptr, align 4
  %"control value 47.31" = alloca ptr, align 4
  %"control value 47.32" = alloca ptr, align 4
  %"control value 47.33" = alloca i32, align 4
  %"control value 47.34" = alloca ptr, align 4
  %"control value 47.35" = alloca ptr, align 4
  %"control value 47.36" = alloca ptr, align 4
  %"control value 47.37" = alloca ptr, align 4
  %"control value 47.38" = alloca ptr, align 4
  %"control value 47.39" = alloca i32, align 4
  %"control value 47.40" = alloca i32, align 4
  %"control value 47.41" = alloca i32, align 4
  %"control value 47.42" = alloca ptr, align 4
  %"control value 47.43" = alloca ptr, align 4
  %"control value 47.44" = alloca ptr, align 4
  %"control value 47.45" = alloca ptr, align 4
  %"control value 47.46" = alloca ptr, align 4
  %"control value 47.47" = alloca ptr, align 4
  %"control value 47.48" = alloca ptr, align 4
  %"control value 47.49" = alloca ptr, align 4
  %"control value 47.50" = alloca i32, align 4
  %"control value 47.51" = alloca ptr, align 4
  %"control value 47.52" = alloca ptr, align 4
  %"control value 47.53" = alloca ptr, align 4
  %"control value 47.54" = alloca ptr, align 4
  %"control value 47.55" = alloca ptr, align 4
  %"control value 47.56" = alloca ptr, align 4
  %"control value 47.57" = alloca ptr, align 4
  %"control value 47.58" = alloca ptr, align 4
  %"control value 47.59" = alloca ptr, align 4
  %"control value 47.60" = alloca ptr, align 4
  %"control value 47.61" = alloca ptr, align 4
  %"control value 47.62" = alloca i32, align 4
  %"control value 47.63" = alloca ptr, align 4
  %"control value 47.64" = alloca i32, align 4
  %"control value 47.65" = alloca i32, align 4
  %"control value 47.66" = alloca i32, align 4
  %"control value 47.67" = alloca i32, align 4
  %"control value 47.68" = alloca i8, align 1
  %"control value 47.69" = alloca ptr, align 4
  %"control value 47.70" = alloca i32, align 4
  %"control value 47.71" = alloca i32, align 4
  %"control value 47.72" = alloca i32, align 4
  %"control value 47.73" = alloca i32, align 4
  %"control value 47.74" = alloca i32, align 4
  %"control value 47.75" = alloca i8, align 1
  %"control value 47.76" = alloca ptr, align 4
  %"control value 47.77" = alloca i32, align 4
  %"control value 47.78" = alloca ptr, align 4
  %"control value 47.79" = alloca ptr, align 4
  %"control value 47.80" = alloca ptr, align 4
  %"control value 47.81" = alloca i32, align 4
  %"control value 47.82" = alloca ptr, align 4
  %"control value 47.83" = alloca ptr, align 4
  %"control value 47.84" = alloca ptr, align 4
  %"control value 47.85" = alloca i32, align 4
  %"control value 47.86" = alloca i32, align 4
  %"control value 47.87" = alloca i32, align 4
  %"control value 47.88" = alloca ptr, align 4
  %"control value 47.89" = alloca ptr, align 4
  %"control value 47.90" = alloca ptr, align 4
  %"control value 47.91" = alloca i32, align 4
  %"control value 47.92" = alloca i32, align 4
  %"control value 47.93" = alloca i32, align 4
  %"control value 47.94" = alloca ptr, align 4
  %"control value 47.95" = alloca ptr, align 4
  %"control value 47.96" = alloca ptr, align 4
  %"control value 47.97" = alloca ptr, align 4
  store ptr %0, ptr %heap, align 1
  store i32 %1, ptr %count, align 1
  store i32 %2, ptr %size, align 1
  %3 = load i32, ptr %count, align 1
  store i32 %3, ptr %"control value 47.0", align 1
  %4 = load i32, ptr %size, align 1
  store i32 %4, ptr %"control value 47.1", align 1
  %5 = load i32, ptr %"control value 47.0", align 1
  %6 = load i32, ptr %"control value 47.1", align 1
  %7 = call i32 @tower.fn.guest_heap_request_size(i32 %5, i32 %6)
  store i32 %7, ptr %"control value 47.2", align 1
  %8 = load i32, ptr %"control value 47.2", align 1
  store i32 %8, ptr %bytes, align 1
  %9 = load i32, ptr %bytes, align 1
  store i32 %9, ptr %"control value 47.3", align 1
  %10 = load i32, ptr %"control value 47.3", align 1
  %11 = icmp eq i32 %10, 0
  %12 = zext i1 %11 to i8
  store i8 %12, ptr %"control value 47.4", align 1
  %13 = load i8, ptr %"control value 47.4", align 1
  %14 = icmp ne i8 %13, 0
  br i1 %14, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %15 = load ptr, ptr %heap, align 1
  store ptr %15, ptr %"control value 47.6", align 1
  %16 = load ptr, ptr %"control value 47.6", align 1
  %17 = getelementptr i8, ptr %16, i32 0
  store ptr %17, ptr %"control value 47.7", align 1
  %18 = load ptr, ptr %"control value 47.7", align 1
  store ptr %18, ptr %link, align 1
  br label %loop

loop:                                             ; preds = %if.end8, %if.end
  %19 = load ptr, ptr %link, align 1
  store ptr %19, ptr %"control value 47.8", align 1
  %20 = load ptr, ptr %"control value 47.8", align 1
  %21 = load ptr, ptr %20, align 1
  store ptr %21, ptr %"control value 47.9", align 1
  %22 = load ptr, ptr %"control value 47.9", align 1
  store ptr %22, ptr %block, align 1
  %23 = load ptr, ptr %block, align 1
  store ptr %23, ptr %"control value 47.10", align 1
  %24 = load ptr, ptr %"control value 47.10", align 1
  %25 = icmp eq ptr %24, null
  %26 = zext i1 %25 to i8
  store i8 %26, ptr %"control value 47.11", align 1
  %27 = load i8, ptr %"control value 47.11", align 1
  %28 = icmp ne i8 %27, 0
  br i1 %28, label %if.body3, label %if.else4

loop.end:                                         ; preds = %if.body3
  %29 = load ptr, ptr %heap, align 1
  store ptr %29, ptr %"control value 47.61", align 1
  %30 = load ptr, ptr %"control value 47.61", align 1
  %31 = getelementptr i8, ptr %30, i32 8
  %32 = load i32, ptr %31, align 1
  store i32 %32, ptr %"control value 47.62", align 1
  %33 = load ptr, ptr %heap, align 1
  store ptr %33, ptr %"control value 47.63", align 1
  %34 = load ptr, ptr %"control value 47.63", align 1
  %35 = getelementptr i8, ptr %34, i32 4
  %36 = load i32, ptr %35, align 1
  store i32 %36, ptr %"control value 47.64", align 1
  %37 = load i32, ptr %"control value 47.62", align 1
  %38 = load i32, ptr %"control value 47.64", align 1
  %39 = sub i32 %37, %38
  store i32 %39, ptr %"control value 47.65", align 1
  %40 = load i32, ptr %"control value 47.65", align 1
  store i32 %40, ptr %remaining, align 1
  %41 = load i32, ptr %remaining, align 1
  store i32 %41, ptr %"control value 47.66", align 1
  store i32 16, ptr %"control value 47.67", align 1
  %42 = load i32, ptr %"control value 47.66", align 1
  %43 = load i32, ptr %"control value 47.67", align 1
  %44 = icmp ult i32 %42, %43
  %45 = zext i1 %44 to i8
  store i8 %45, ptr %"control value 47.68", align 1
  %46 = load i8, ptr %"control value 47.68", align 1
  %47 = icmp ne i8 %46, 0
  br i1 %47, label %if.body12, label %if.else13

if.body3:                                         ; preds = %loop
  br label %loop.end

if.else4:                                         ; preds = %loop
  br label %if.end5

if.end5:                                          ; preds = %if.else4
  %48 = load ptr, ptr %block, align 1
  store ptr %48, ptr %"control value 47.12", align 1
  %49 = load ptr, ptr %"control value 47.12", align 1
  %50 = getelementptr i8, ptr %49, i32 0
  %51 = load i32, ptr %50, align 1
  store i32 %51, ptr %"control value 47.13", align 1
  %52 = load i32, ptr %bytes, align 1
  store i32 %52, ptr %"control value 47.14", align 1
  %53 = load i32, ptr %"control value 47.13", align 1
  %54 = load i32, ptr %"control value 47.14", align 1
  %55 = icmp uge i32 %53, %54
  %56 = zext i1 %55 to i8
  store i8 %56, ptr %"control value 47.15", align 1
  %57 = load i8, ptr %"control value 47.15", align 1
  %58 = icmp ne i8 %57, 0
  br i1 %58, label %if.body6, label %if.else7

if.body6:                                         ; preds = %if.end5
  %59 = load ptr, ptr %block, align 1
  store ptr %59, ptr %"control value 47.16", align 1
  %60 = load ptr, ptr %"control value 47.16", align 1
  %61 = getelementptr i8, ptr %60, i32 0
  %62 = load i32, ptr %61, align 1
  store i32 %62, ptr %"control value 47.17", align 1
  %63 = load i32, ptr %bytes, align 1
  store i32 %63, ptr %"control value 47.18", align 1
  %64 = load i32, ptr %"control value 47.17", align 1
  %65 = load i32, ptr %"control value 47.18", align 1
  %66 = sub i32 %64, %65
  store i32 %66, ptr %"control value 47.19", align 1
  %67 = load i32, ptr %"control value 47.19", align 1
  store i32 %67, ptr %spare, align 1
  %68 = load i32, ptr %spare, align 1
  store i32 %68, ptr %"control value 47.22", align 1
  store i32 32, ptr %"control value 47.23", align 1
  %69 = load i32, ptr %"control value 47.22", align 1
  %70 = load i32, ptr %"control value 47.23", align 1
  %71 = icmp uge i32 %69, %70
  %72 = zext i1 %71 to i8
  store i8 %72, ptr %"control value 47.24", align 1
  %73 = load i8, ptr %"control value 47.24", align 1
  %74 = icmp ne i8 %73, 0
  br i1 %74, label %if.body9, label %if.else10

if.else7:                                         ; preds = %if.end5
  br label %if.end8

if.end8:                                          ; preds = %if.else7
  store ptr %link, ptr %"control value 47.58", align 1
  %75 = load ptr, ptr %block, align 1
  store ptr %75, ptr %"control value 47.59", align 1
  %76 = load ptr, ptr %"control value 47.59", align 1
  %77 = getelementptr i8, ptr %76, i32 4
  store ptr %77, ptr %"control value 47.60", align 1
  %78 = load ptr, ptr %"control value 47.58", align 1
  %79 = load ptr, ptr %"control value 47.60", align 1
  store ptr %79, ptr %78, align 1
  br label %loop

if.body9:                                         ; preds = %if.body6
  %80 = load ptr, ptr %block, align 1
  store ptr %80, ptr %"control value 47.25", align 1
  %81 = load ptr, ptr %"control value 47.25", align 1
  store ptr %81, ptr %"control value 47.26", align 1
  %82 = load ptr, ptr %"control value 47.26", align 1
  store ptr %82, ptr %data, align 1
  store ptr %data, ptr %"control value 47.27", align 1
  %83 = load ptr, ptr %data, align 1
  store ptr %83, ptr %"control value 47.28", align 1
  store i32 16, ptr %"control value 47.29", align 1
  %84 = load ptr, ptr %"control value 47.28", align 1
  %85 = load i32, ptr %"control value 47.29", align 1
  %86 = mul i32 %85, 1
  %87 = getelementptr i8, ptr %84, i32 %86
  store ptr %87, ptr %"control value 47.30", align 1
  %88 = load ptr, ptr %"control value 47.27", align 1
  %89 = load ptr, ptr %"control value 47.30", align 1
  store ptr %89, ptr %88, align 1
  store ptr %data, ptr %"control value 47.31", align 1
  %90 = load ptr, ptr %data, align 1
  store ptr %90, ptr %"control value 47.32", align 1
  %91 = load i32, ptr %bytes, align 1
  store i32 %91, ptr %"control value 47.33", align 1
  %92 = load ptr, ptr %"control value 47.32", align 1
  %93 = load i32, ptr %"control value 47.33", align 1
  %94 = mul i32 %93, 1
  %95 = getelementptr i8, ptr %92, i32 %94
  store ptr %95, ptr %"control value 47.34", align 1
  %96 = load ptr, ptr %"control value 47.31", align 1
  %97 = load ptr, ptr %"control value 47.34", align 1
  store ptr %97, ptr %96, align 1
  %98 = load ptr, ptr %data, align 1
  store ptr %98, ptr %"control value 47.35", align 1
  %99 = load ptr, ptr %"control value 47.35", align 1
  store ptr %99, ptr %"control value 47.36", align 1
  %100 = load ptr, ptr %"control value 47.36", align 1
  store ptr %100, ptr %remainder, align 1
  %101 = load ptr, ptr %remainder, align 1
  store ptr %101, ptr %"control value 47.37", align 1
  %102 = load ptr, ptr %"control value 47.37", align 1
  %103 = getelementptr i8, ptr %102, i32 0
  store ptr %103, ptr %"control value 47.38", align 1
  %104 = load i32, ptr %spare, align 1
  store i32 %104, ptr %"control value 47.39", align 1
  store i32 16, ptr %"control value 47.40", align 1
  %105 = load i32, ptr %"control value 47.39", align 1
  %106 = load i32, ptr %"control value 47.40", align 1
  %107 = sub i32 %105, %106
  store i32 %107, ptr %"control value 47.41", align 1
  %108 = load ptr, ptr %"control value 47.38", align 1
  %109 = load i32, ptr %"control value 47.41", align 1
  store i32 %109, ptr %108, align 1
  %110 = load ptr, ptr %remainder, align 1
  store ptr %110, ptr %"control value 47.42", align 1
  %111 = load ptr, ptr %"control value 47.42", align 1
  %112 = getelementptr i8, ptr %111, i32 4
  store ptr %112, ptr %"control value 47.43", align 1
  %113 = load ptr, ptr %block, align 1
  store ptr %113, ptr %"control value 47.44", align 1
  %114 = load ptr, ptr %"control value 47.44", align 1
  %115 = getelementptr i8, ptr %114, i32 4
  %116 = load ptr, ptr %115, align 1
  store ptr %116, ptr %"control value 47.45", align 1
  %117 = load ptr, ptr %"control value 47.43", align 1
  %118 = load ptr, ptr %"control value 47.45", align 1
  store ptr %118, ptr %117, align 1
  %119 = load ptr, ptr %link, align 1
  store ptr %119, ptr %"control value 47.46", align 1
  %120 = load ptr, ptr %remainder, align 1
  store ptr %120, ptr %"control value 47.47", align 1
  %121 = load ptr, ptr %"control value 47.46", align 1
  %122 = load ptr, ptr %"control value 47.47", align 1
  store ptr %122, ptr %121, align 1
  %123 = load ptr, ptr %block, align 1
  store ptr %123, ptr %"control value 47.48", align 1
  %124 = load ptr, ptr %"control value 47.48", align 1
  %125 = getelementptr i8, ptr %124, i32 0
  store ptr %125, ptr %"control value 47.49", align 1
  %126 = load i32, ptr %bytes, align 1
  store i32 %126, ptr %"control value 47.50", align 1
  %127 = load ptr, ptr %"control value 47.49", align 1
  %128 = load i32, ptr %"control value 47.50", align 1
  store i32 %128, ptr %127, align 1
  br label %if.end11

if.else10:                                        ; preds = %if.body6
  %129 = load ptr, ptr %link, align 1
  store ptr %129, ptr %"control value 47.51", align 1
  %130 = load ptr, ptr %block, align 1
  store ptr %130, ptr %"control value 47.52", align 1
  %131 = load ptr, ptr %"control value 47.52", align 1
  %132 = getelementptr i8, ptr %131, i32 4
  %133 = load ptr, ptr %132, align 1
  store ptr %133, ptr %"control value 47.53", align 1
  %134 = load ptr, ptr %"control value 47.51", align 1
  %135 = load ptr, ptr %"control value 47.53", align 1
  store ptr %135, ptr %134, align 1
  br label %if.end11

if.end11:                                         ; preds = %if.else10, %if.body9
  %136 = load ptr, ptr %block, align 1
  store ptr %136, ptr %"control value 47.54", align 1
  %137 = load ptr, ptr %"control value 47.54", align 1
  %138 = getelementptr i8, ptr %137, i32 16
  store ptr %138, ptr %"control value 47.55", align 1
  %139 = load ptr, ptr %"control value 47.55", align 1
  store ptr %139, ptr %result, align 1
  %140 = load ptr, ptr %result, align 1
  store ptr %140, ptr %"control value 47.56", align 1
  %141 = load ptr, ptr %"control value 47.56", align 1
  store ptr %141, ptr %"control value 47.57", align 1
  %142 = load ptr, ptr %"control value 47.57", align 1
  ret ptr %142

if.body12:                                        ; preds = %loop.end
  ret ptr null

if.else13:                                        ; preds = %loop.end
  br label %if.end14

if.end14:                                         ; preds = %if.else13
  store ptr %remaining, ptr %"control value 47.69", align 1
  %143 = load i32, ptr %remaining, align 1
  store i32 %143, ptr %"control value 47.70", align 1
  store i32 16, ptr %"control value 47.71", align 1
  %144 = load i32, ptr %"control value 47.70", align 1
  %145 = load i32, ptr %"control value 47.71", align 1
  %146 = sub i32 %144, %145
  store i32 %146, ptr %"control value 47.72", align 1
  %147 = load ptr, ptr %"control value 47.69", align 1
  %148 = load i32, ptr %"control value 47.72", align 1
  store i32 %148, ptr %147, align 1
  %149 = load i32, ptr %remaining, align 1
  store i32 %149, ptr %"control value 47.73", align 1
  %150 = load i32, ptr %bytes, align 1
  store i32 %150, ptr %"control value 47.74", align 1
  %151 = load i32, ptr %"control value 47.73", align 1
  %152 = load i32, ptr %"control value 47.74", align 1
  %153 = icmp ult i32 %151, %152
  %154 = zext i1 %153 to i8
  store i8 %154, ptr %"control value 47.75", align 1
  %155 = load i8, ptr %"control value 47.75", align 1
  %156 = icmp ne i8 %155, 0
  br i1 %156, label %if.body15, label %if.else16

if.body15:                                        ; preds = %if.end14
  ret ptr null

if.else16:                                        ; preds = %if.end14
  br label %if.end17

if.end17:                                         ; preds = %if.else16
  %157 = load ptr, ptr %heap, align 1
  store ptr %157, ptr %"control value 47.76", align 1
  %158 = load ptr, ptr %"control value 47.76", align 1
  %159 = getelementptr i8, ptr %158, i32 4
  %160 = load i32, ptr %159, align 1
  store i32 %160, ptr %"control value 47.77", align 1
  %161 = load i32, ptr %"control value 47.77", align 1
  %162 = inttoptr i32 %161 to ptr
  store ptr %162, ptr %"control value 47.78", align 1
  %163 = load ptr, ptr %"control value 47.78", align 1
  store ptr %163, ptr %block1, align 1
  %164 = load ptr, ptr %block1, align 1
  store ptr %164, ptr %"control value 47.79", align 1
  %165 = load ptr, ptr %"control value 47.79", align 1
  %166 = getelementptr i8, ptr %165, i32 0
  store ptr %166, ptr %"control value 47.80", align 1
  %167 = load i32, ptr %bytes, align 1
  store i32 %167, ptr %"control value 47.81", align 1
  %168 = load ptr, ptr %"control value 47.80", align 1
  %169 = load i32, ptr %"control value 47.81", align 1
  store i32 %169, ptr %168, align 1
  %170 = load ptr, ptr %heap, align 1
  store ptr %170, ptr %"control value 47.82", align 1
  %171 = load ptr, ptr %"control value 47.82", align 1
  %172 = getelementptr i8, ptr %171, i32 4
  store ptr %172, ptr %"control value 47.83", align 1
  %173 = load ptr, ptr %heap, align 1
  store ptr %173, ptr %"control value 47.84", align 1
  %174 = load ptr, ptr %"control value 47.84", align 1
  %175 = getelementptr i8, ptr %174, i32 4
  %176 = load i32, ptr %175, align 1
  store i32 %176, ptr %"control value 47.85", align 1
  store i32 16, ptr %"control value 47.86", align 1
  %177 = load i32, ptr %"control value 47.85", align 1
  %178 = load i32, ptr %"control value 47.86", align 1
  %179 = add i32 %177, %178
  store i32 %179, ptr %"control value 47.87", align 1
  %180 = load ptr, ptr %"control value 47.83", align 1
  %181 = load i32, ptr %"control value 47.87", align 1
  store i32 %181, ptr %180, align 1
  %182 = load ptr, ptr %heap, align 1
  store ptr %182, ptr %"control value 47.88", align 1
  %183 = load ptr, ptr %"control value 47.88", align 1
  %184 = getelementptr i8, ptr %183, i32 4
  store ptr %184, ptr %"control value 47.89", align 1
  %185 = load ptr, ptr %heap, align 1
  store ptr %185, ptr %"control value 47.90", align 1
  %186 = load ptr, ptr %"control value 47.90", align 1
  %187 = getelementptr i8, ptr %186, i32 4
  %188 = load i32, ptr %187, align 1
  store i32 %188, ptr %"control value 47.91", align 1
  %189 = load i32, ptr %bytes, align 1
  store i32 %189, ptr %"control value 47.92", align 1
  %190 = load i32, ptr %"control value 47.91", align 1
  %191 = load i32, ptr %"control value 47.92", align 1
  %192 = add i32 %190, %191
  store i32 %192, ptr %"control value 47.93", align 1
  %193 = load ptr, ptr %"control value 47.89", align 1
  %194 = load i32, ptr %"control value 47.93", align 1
  store i32 %194, ptr %193, align 1
  %195 = load ptr, ptr %block1, align 1
  store ptr %195, ptr %"control value 47.94", align 1
  %196 = load ptr, ptr %"control value 47.94", align 1
  %197 = getelementptr i8, ptr %196, i32 16
  store ptr %197, ptr %"control value 47.95", align 1
  %198 = load ptr, ptr %"control value 47.95", align 1
  store ptr %198, ptr %result2, align 1
  %199 = load ptr, ptr %result2, align 1
  store ptr %199, ptr %"control value 47.96", align 1
  %200 = load ptr, ptr %"control value 47.96", align 1
  store ptr %200, ptr %"control value 47.97", align 1
  %201 = load ptr, ptr %"control value 47.97", align 1
  ret ptr %201
}

define internal void @tower.fn.guest_heap_merge(ptr %0) {
entry:
  %block = alloca ptr, align 4
  %next = alloca ptr, align 4
  %data = alloca ptr, align 4
  %end = alloca ptr, align 4
  %"control value 48.0" = alloca ptr, align 4
  %"control value 48.1" = alloca ptr, align 4
  %"control value 48.2" = alloca ptr, align 4
  %"control value 48.3" = alloca i8, align 1
  %"control value 48.4" = alloca ptr, align 4
  %"control value 48.5" = alloca ptr, align 4
  %"control value 48.6" = alloca ptr, align 4
  %"control value 48.7" = alloca ptr, align 4
  %"control value 48.8" = alloca ptr, align 4
  %"control value 48.9" = alloca ptr, align 4
  %"control value 48.10" = alloca ptr, align 4
  %"control value 48.11" = alloca i32, align 4
  %"control value 48.12" = alloca ptr, align 4
  %"control value 48.13" = alloca ptr, align 4
  %"control value 48.14" = alloca ptr, align 4
  %"control value 48.15" = alloca ptr, align 4
  %"control value 48.16" = alloca i8, align 1
  %"control value 48.17" = alloca ptr, align 4
  %"control value 48.18" = alloca ptr, align 4
  %"control value 48.19" = alloca ptr, align 4
  %"control value 48.20" = alloca i32, align 4
  %"control value 48.21" = alloca i32, align 4
  %"control value 48.22" = alloca i32, align 4
  %"control value 48.23" = alloca ptr, align 4
  %"control value 48.24" = alloca ptr, align 4
  %"control value 48.25" = alloca ptr, align 4
  %"control value 48.26" = alloca i32, align 4
  %"control value 48.27" = alloca ptr, align 4
  %"control value 48.28" = alloca i32, align 4
  %"control value 48.29" = alloca i32, align 4
  %"control value 48.30" = alloca ptr, align 4
  %"control value 48.31" = alloca ptr, align 4
  %"control value 48.32" = alloca ptr, align 4
  %"control value 48.33" = alloca ptr, align 4
  store ptr %0, ptr %block, align 1
  %1 = load ptr, ptr %block, align 1
  store ptr %1, ptr %"control value 48.0", align 1
  %2 = load ptr, ptr %"control value 48.0", align 1
  %3 = getelementptr i8, ptr %2, i32 4
  %4 = load ptr, ptr %3, align 1
  store ptr %4, ptr %"control value 48.1", align 1
  %5 = load ptr, ptr %"control value 48.1", align 1
  store ptr %5, ptr %next, align 1
  %6 = load ptr, ptr %next, align 1
  store ptr %6, ptr %"control value 48.2", align 1
  %7 = load ptr, ptr %"control value 48.2", align 1
  %8 = icmp ne ptr %7, null
  %9 = zext i1 %8 to i8
  store i8 %9, ptr %"control value 48.3", align 1
  %10 = load i8, ptr %"control value 48.3", align 1
  %11 = icmp ne i8 %10, 0
  br i1 %11, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %12 = load ptr, ptr %block, align 1
  store ptr %12, ptr %"control value 48.4", align 1
  %13 = load ptr, ptr %"control value 48.4", align 1
  %14 = getelementptr i8, ptr %13, i32 16
  store ptr %14, ptr %"control value 48.5", align 1
  %15 = load ptr, ptr %"control value 48.5", align 1
  store ptr %15, ptr %data, align 1
  %16 = load ptr, ptr %data, align 1
  store ptr %16, ptr %"control value 48.6", align 1
  %17 = load ptr, ptr %"control value 48.6", align 1
  store ptr %17, ptr %"control value 48.7", align 1
  %18 = load ptr, ptr %"control value 48.7", align 1
  store ptr %18, ptr %end, align 1
  store ptr %end, ptr %"control value 48.8", align 1
  %19 = load ptr, ptr %end, align 1
  store ptr %19, ptr %"control value 48.9", align 1
  %20 = load ptr, ptr %block, align 1
  store ptr %20, ptr %"control value 48.10", align 1
  %21 = load ptr, ptr %"control value 48.10", align 1
  %22 = getelementptr i8, ptr %21, i32 0
  %23 = load i32, ptr %22, align 1
  store i32 %23, ptr %"control value 48.11", align 1
  %24 = load ptr, ptr %"control value 48.9", align 1
  %25 = load i32, ptr %"control value 48.11", align 1
  %26 = mul i32 %25, 1
  %27 = getelementptr i8, ptr %24, i32 %26
  store ptr %27, ptr %"control value 48.12", align 1
  %28 = load ptr, ptr %"control value 48.8", align 1
  %29 = load ptr, ptr %"control value 48.12", align 1
  store ptr %29, ptr %28, align 1
  %30 = load ptr, ptr %end, align 1
  store ptr %30, ptr %"control value 48.13", align 1
  %31 = load ptr, ptr %next, align 1
  store ptr %31, ptr %"control value 48.14", align 1
  %32 = load ptr, ptr %"control value 48.14", align 1
  store ptr %32, ptr %"control value 48.15", align 1
  %33 = load ptr, ptr %"control value 48.13", align 1
  %34 = load ptr, ptr %"control value 48.15", align 1
  %35 = icmp eq ptr %33, %34
  %36 = zext i1 %35 to i8
  store i8 %36, ptr %"control value 48.16", align 1
  %37 = load i8, ptr %"control value 48.16", align 1
  %38 = icmp ne i8 %37, 0
  br i1 %38, label %if.body1, label %if.else2

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.end3, %if.else
  ret void

if.body1:                                         ; preds = %if.body
  %39 = load ptr, ptr %block, align 1
  store ptr %39, ptr %"control value 48.17", align 1
  %40 = load ptr, ptr %"control value 48.17", align 1
  %41 = getelementptr i8, ptr %40, i32 0
  store ptr %41, ptr %"control value 48.18", align 1
  %42 = load ptr, ptr %block, align 1
  store ptr %42, ptr %"control value 48.19", align 1
  %43 = load ptr, ptr %"control value 48.19", align 1
  %44 = getelementptr i8, ptr %43, i32 0
  %45 = load i32, ptr %44, align 1
  store i32 %45, ptr %"control value 48.20", align 1
  store i32 16, ptr %"control value 48.21", align 1
  %46 = load i32, ptr %"control value 48.20", align 1
  %47 = load i32, ptr %"control value 48.21", align 1
  %48 = add i32 %46, %47
  store i32 %48, ptr %"control value 48.22", align 1
  %49 = load ptr, ptr %"control value 48.18", align 1
  %50 = load i32, ptr %"control value 48.22", align 1
  store i32 %50, ptr %49, align 1
  %51 = load ptr, ptr %block, align 1
  store ptr %51, ptr %"control value 48.23", align 1
  %52 = load ptr, ptr %"control value 48.23", align 1
  %53 = getelementptr i8, ptr %52, i32 0
  store ptr %53, ptr %"control value 48.24", align 1
  %54 = load ptr, ptr %block, align 1
  store ptr %54, ptr %"control value 48.25", align 1
  %55 = load ptr, ptr %"control value 48.25", align 1
  %56 = getelementptr i8, ptr %55, i32 0
  %57 = load i32, ptr %56, align 1
  store i32 %57, ptr %"control value 48.26", align 1
  %58 = load ptr, ptr %next, align 1
  store ptr %58, ptr %"control value 48.27", align 1
  %59 = load ptr, ptr %"control value 48.27", align 1
  %60 = getelementptr i8, ptr %59, i32 0
  %61 = load i32, ptr %60, align 1
  store i32 %61, ptr %"control value 48.28", align 1
  %62 = load i32, ptr %"control value 48.26", align 1
  %63 = load i32, ptr %"control value 48.28", align 1
  %64 = add i32 %62, %63
  store i32 %64, ptr %"control value 48.29", align 1
  %65 = load ptr, ptr %"control value 48.24", align 1
  %66 = load i32, ptr %"control value 48.29", align 1
  store i32 %66, ptr %65, align 1
  %67 = load ptr, ptr %block, align 1
  store ptr %67, ptr %"control value 48.30", align 1
  %68 = load ptr, ptr %"control value 48.30", align 1
  %69 = getelementptr i8, ptr %68, i32 4
  store ptr %69, ptr %"control value 48.31", align 1
  %70 = load ptr, ptr %next, align 1
  store ptr %70, ptr %"control value 48.32", align 1
  %71 = load ptr, ptr %"control value 48.32", align 1
  %72 = getelementptr i8, ptr %71, i32 4
  %73 = load ptr, ptr %72, align 1
  store ptr %73, ptr %"control value 48.33", align 1
  %74 = load ptr, ptr %"control value 48.31", align 1
  %75 = load ptr, ptr %"control value 48.33", align 1
  store ptr %75, ptr %74, align 1
  br label %if.end3

if.else2:                                         ; preds = %if.body
  br label %if.end3

if.end3:                                          ; preds = %if.else2, %if.body1
  br label %if.end
}

define void @guest_heap_free(ptr %0, ptr %1) {
entry:
  %heap = alloca ptr, align 4
  %pointer = alloca ptr, align 4
  %absent = alloca i8, align 1
  %block = alloca ptr, align 4
  %address = alloca i32, align 4
  %previous = alloca ptr, align 4
  %link = alloca ptr, align 4
  %previous_link = alloca ptr, align 4
  %next = alloca ptr, align 4
  %data = alloca ptr, align 4
  %previous_end = alloca ptr, align 4
  %adjacent = alloca i8, align 1
  %data1 = alloca ptr, align 4
  %end = alloca i32, align 4
  %"control value 49.0" = alloca ptr, align 4
  %"control value 49.1" = alloca i8, align 1
  %"control value 49.2" = alloca i8, align 1
  %"control value 49.3" = alloca ptr, align 4
  %"control value 49.4" = alloca ptr, align 4
  %"control value 49.5" = alloca ptr, align 4
  %"control value 49.6" = alloca ptr, align 4
  %"control value 49.7" = alloca ptr, align 4
  %"control value 49.8" = alloca ptr, align 4
  %"control value 49.9" = alloca i32, align 4
  %"control value 49.10" = alloca ptr, align 4
  %"control value 49.11" = alloca ptr, align 4
  %"control value 49.12" = alloca ptr, align 4
  %"control value 49.13" = alloca ptr, align 4
  %"control value 49.14" = alloca ptr, align 4
  %"control value 49.15" = alloca ptr, align 4
  %"control value 49.16" = alloca ptr, align 4
  %"control value 49.17" = alloca i8, align 1
  %"control value 49.18" = alloca i8, align 1
  %"control value 49.19" = alloca ptr, align 4
  %"control value 49.20" = alloca i32, align 4
  %"control value 49.21" = alloca i32, align 4
  %"control value 49.22" = alloca i8, align 1
  %"control value 49.23" = alloca ptr, align 4
  %"control value 49.24" = alloca ptr, align 4
  %"control value 49.25" = alloca ptr, align 4
  %"control value 49.26" = alloca ptr, align 4
  %"control value 49.27" = alloca ptr, align 4
  %"control value 49.28" = alloca ptr, align 4
  %"control value 49.29" = alloca ptr, align 4
  %"control value 49.30" = alloca ptr, align 4
  %"control value 49.31" = alloca ptr, align 4
  %"control value 49.32" = alloca ptr, align 4
  %"control value 49.33" = alloca ptr, align 4
  %"control value 49.34" = alloca ptr, align 4
  %"control value 49.35" = alloca ptr, align 4
  %"control value 49.36" = alloca ptr, align 4
  %"control value 49.37" = alloca ptr, align 4
  %"control value 49.38" = alloca i8, align 1
  %"control value 49.39" = alloca ptr, align 4
  %"control value 49.40" = alloca ptr, align 4
  %"control value 49.41" = alloca ptr, align 4
  %"control value 49.42" = alloca ptr, align 4
  %"control value 49.43" = alloca ptr, align 4
  %"control value 49.44" = alloca ptr, align 4
  %"control value 49.45" = alloca ptr, align 4
  %"control value 49.46" = alloca i32, align 4
  %"control value 49.47" = alloca ptr, align 4
  %"control value 49.48" = alloca ptr, align 4
  %"control value 49.49" = alloca ptr, align 4
  %"control value 49.50" = alloca ptr, align 4
  %"control value 49.51" = alloca i8, align 1
  %"control value 49.52" = alloca ptr, align 4
  %"control value 49.53" = alloca i8, align 1
  %"control value 49.54" = alloca ptr, align 4
  %"control value 49.55" = alloca ptr, align 4
  %"control value 49.56" = alloca ptr, align 4
  %"control value 49.57" = alloca ptr, align 4
  %"control value 49.58" = alloca ptr, align 4
  %"control value 49.59" = alloca ptr, align 4
  %"control value 49.60" = alloca ptr, align 4
  %"control value 49.61" = alloca i32, align 4
  %"control value 49.62" = alloca ptr, align 4
  %"control value 49.63" = alloca i32, align 4
  %"control value 49.64" = alloca i32, align 4
  %"control value 49.65" = alloca i32, align 4
  %"control value 49.66" = alloca ptr, align 4
  %"control value 49.67" = alloca i32, align 4
  %"control value 49.68" = alloca i8, align 1
  %"control value 49.69" = alloca ptr, align 4
  %"control value 49.70" = alloca ptr, align 4
  %"control value 49.71" = alloca ptr, align 4
  %"control value 49.72" = alloca i32, align 4
  %"control value 49.73" = alloca ptr, align 4
  %"control value 49.74" = alloca ptr, align 4
  %"control value 49.75" = alloca ptr, align 4
  store ptr %0, ptr %heap, align 1
  store ptr %1, ptr %pointer, align 1
  %2 = load ptr, ptr %pointer, align 1
  store ptr %2, ptr %"control value 49.0", align 1
  %3 = load ptr, ptr %"control value 49.0", align 1
  %4 = icmp eq ptr %3, null
  %5 = zext i1 %4 to i8
  store i8 %5, ptr %"control value 49.1", align 1
  %6 = load i8, ptr %"control value 49.1", align 1
  store i8 %6, ptr %absent, align 1
  %7 = load i8, ptr %absent, align 1
  store i8 %7, ptr %"control value 49.2", align 1
  %8 = load i8, ptr %"control value 49.2", align 1
  %9 = icmp ne i8 %8, 0
  br i1 %9, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret void

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %10 = load ptr, ptr %pointer, align 1
  store ptr %10, ptr %"control value 49.3", align 1
  %11 = load ptr, ptr %"control value 49.3", align 1
  store ptr %11, ptr %"control value 49.4", align 1
  %12 = load ptr, ptr %"control value 49.4", align 1
  store ptr %12, ptr %block, align 1
  store ptr %block, ptr %"control value 49.5", align 1
  %13 = load ptr, ptr %"control value 49.5", align 1
  %14 = load ptr, ptr %13, align 1
  store ptr %14, ptr %"control value 49.6", align 1
  %15 = load ptr, ptr %"control value 49.6", align 1
  %16 = getelementptr i8, ptr %15, i32 -16
  store ptr %16, ptr %"control value 49.7", align 1
  %17 = load ptr, ptr %"control value 49.5", align 1
  %18 = load ptr, ptr %"control value 49.7", align 1
  store ptr %18, ptr %17, align 1
  %19 = load ptr, ptr %block, align 1
  store ptr %19, ptr %"control value 49.8", align 1
  %20 = load ptr, ptr %"control value 49.8", align 1
  %21 = ptrtoint ptr %20 to i32
  store i32 %21, ptr %"control value 49.9", align 1
  %22 = load i32, ptr %"control value 49.9", align 1
  store i32 %22, ptr %address, align 1
  store ptr null, ptr %previous, align 1
  %23 = load ptr, ptr %heap, align 1
  store ptr %23, ptr %"control value 49.10", align 1
  %24 = load ptr, ptr %"control value 49.10", align 1
  %25 = getelementptr i8, ptr %24, i32 0
  store ptr %25, ptr %"control value 49.11", align 1
  %26 = load ptr, ptr %"control value 49.11", align 1
  store ptr %26, ptr %link, align 1
  %27 = load ptr, ptr %link, align 1
  store ptr %27, ptr %"control value 49.12", align 1
  %28 = load ptr, ptr %"control value 49.12", align 1
  store ptr %28, ptr %previous_link, align 1
  br label %loop

loop:                                             ; preds = %if.end7, %if.end
  %29 = load ptr, ptr %link, align 1
  store ptr %29, ptr %"control value 49.13", align 1
  %30 = load ptr, ptr %"control value 49.13", align 1
  %31 = load ptr, ptr %30, align 1
  store ptr %31, ptr %"control value 49.14", align 1
  %32 = load ptr, ptr %"control value 49.14", align 1
  store ptr %32, ptr %next, align 1
  store ptr %absent, ptr %"control value 49.15", align 1
  %33 = load ptr, ptr %next, align 1
  store ptr %33, ptr %"control value 49.16", align 1
  %34 = load ptr, ptr %"control value 49.16", align 1
  %35 = icmp eq ptr %34, null
  %36 = zext i1 %35 to i8
  store i8 %36, ptr %"control value 49.17", align 1
  %37 = load ptr, ptr %"control value 49.15", align 1
  %38 = load i8, ptr %"control value 49.17", align 1
  store i8 %38, ptr %37, align 1
  %39 = load i8, ptr %absent, align 1
  store i8 %39, ptr %"control value 49.18", align 1
  %40 = load i8, ptr %"control value 49.18", align 1
  %41 = icmp ne i8 %40, 0
  br i1 %41, label %if.body2, label %if.else3

loop.end:                                         ; preds = %if.body5, %if.body2
  %42 = load ptr, ptr %block, align 1
  store ptr %42, ptr %"control value 49.30", align 1
  %43 = load ptr, ptr %"control value 49.30", align 1
  %44 = getelementptr i8, ptr %43, i32 4
  store ptr %44, ptr %"control value 49.31", align 1
  %45 = load ptr, ptr %link, align 1
  store ptr %45, ptr %"control value 49.32", align 1
  %46 = load ptr, ptr %"control value 49.32", align 1
  %47 = load ptr, ptr %46, align 1
  store ptr %47, ptr %"control value 49.33", align 1
  %48 = load ptr, ptr %"control value 49.31", align 1
  %49 = load ptr, ptr %"control value 49.33", align 1
  store ptr %49, ptr %48, align 1
  %50 = load ptr, ptr %link, align 1
  store ptr %50, ptr %"control value 49.34", align 1
  %51 = load ptr, ptr %block, align 1
  store ptr %51, ptr %"control value 49.35", align 1
  %52 = load ptr, ptr %"control value 49.34", align 1
  %53 = load ptr, ptr %"control value 49.35", align 1
  store ptr %53, ptr %52, align 1
  %54 = load ptr, ptr %block, align 1
  store ptr %54, ptr %"control value 49.36", align 1
  %55 = load ptr, ptr %"control value 49.36", align 1
  call void @tower.fn.guest_heap_merge(ptr %55)
  %56 = load ptr, ptr %previous, align 1
  store ptr %56, ptr %"control value 49.37", align 1
  %57 = load ptr, ptr %"control value 49.37", align 1
  %58 = icmp ne ptr %57, null
  %59 = zext i1 %58 to i8
  store i8 %59, ptr %"control value 49.38", align 1
  %60 = load i8, ptr %"control value 49.38", align 1
  %61 = icmp ne i8 %60, 0
  br i1 %61, label %if.body8, label %if.else9

if.body2:                                         ; preds = %loop
  br label %loop.end

if.else3:                                         ; preds = %loop
  br label %if.end4

if.end4:                                          ; preds = %if.else3
  %62 = load ptr, ptr %next, align 1
  store ptr %62, ptr %"control value 49.19", align 1
  %63 = load ptr, ptr %"control value 49.19", align 1
  %64 = ptrtoint ptr %63 to i32
  store i32 %64, ptr %"control value 49.20", align 1
  %65 = load i32, ptr %address, align 1
  store i32 %65, ptr %"control value 49.21", align 1
  %66 = load i32, ptr %"control value 49.20", align 1
  %67 = load i32, ptr %"control value 49.21", align 1
  %68 = icmp uge i32 %66, %67
  %69 = zext i1 %68 to i8
  store i8 %69, ptr %"control value 49.22", align 1
  %70 = load i8, ptr %"control value 49.22", align 1
  %71 = icmp ne i8 %70, 0
  br i1 %71, label %if.body5, label %if.else6

if.body5:                                         ; preds = %if.end4
  br label %loop.end

if.else6:                                         ; preds = %if.end4
  br label %if.end7

if.end7:                                          ; preds = %if.else6
  store ptr %previous, ptr %"control value 49.23", align 1
  %72 = load ptr, ptr %next, align 1
  store ptr %72, ptr %"control value 49.24", align 1
  %73 = load ptr, ptr %"control value 49.23", align 1
  %74 = load ptr, ptr %"control value 49.24", align 1
  store ptr %74, ptr %73, align 1
  store ptr %previous_link, ptr %"control value 49.25", align 1
  %75 = load ptr, ptr %link, align 1
  store ptr %75, ptr %"control value 49.26", align 1
  %76 = load ptr, ptr %"control value 49.25", align 1
  %77 = load ptr, ptr %"control value 49.26", align 1
  store ptr %77, ptr %76, align 1
  store ptr %link, ptr %"control value 49.27", align 1
  %78 = load ptr, ptr %next, align 1
  store ptr %78, ptr %"control value 49.28", align 1
  %79 = load ptr, ptr %"control value 49.28", align 1
  %80 = getelementptr i8, ptr %79, i32 4
  store ptr %80, ptr %"control value 49.29", align 1
  %81 = load ptr, ptr %"control value 49.27", align 1
  %82 = load ptr, ptr %"control value 49.29", align 1
  store ptr %82, ptr %81, align 1
  br label %loop

if.body8:                                         ; preds = %loop.end
  %83 = load ptr, ptr %previous, align 1
  store ptr %83, ptr %"control value 49.39", align 1
  %84 = load ptr, ptr %"control value 49.39", align 1
  %85 = getelementptr i8, ptr %84, i32 16
  store ptr %85, ptr %"control value 49.40", align 1
  %86 = load ptr, ptr %"control value 49.40", align 1
  store ptr %86, ptr %data, align 1
  %87 = load ptr, ptr %data, align 1
  store ptr %87, ptr %"control value 49.41", align 1
  %88 = load ptr, ptr %"control value 49.41", align 1
  store ptr %88, ptr %"control value 49.42", align 1
  %89 = load ptr, ptr %"control value 49.42", align 1
  store ptr %89, ptr %previous_end, align 1
  store ptr %previous_end, ptr %"control value 49.43", align 1
  %90 = load ptr, ptr %previous_end, align 1
  store ptr %90, ptr %"control value 49.44", align 1
  %91 = load ptr, ptr %previous, align 1
  store ptr %91, ptr %"control value 49.45", align 1
  %92 = load ptr, ptr %"control value 49.45", align 1
  %93 = getelementptr i8, ptr %92, i32 0
  %94 = load i32, ptr %93, align 1
  store i32 %94, ptr %"control value 49.46", align 1
  %95 = load ptr, ptr %"control value 49.44", align 1
  %96 = load i32, ptr %"control value 49.46", align 1
  %97 = mul i32 %96, 1
  %98 = getelementptr i8, ptr %95, i32 %97
  store ptr %98, ptr %"control value 49.47", align 1
  %99 = load ptr, ptr %"control value 49.43", align 1
  %100 = load ptr, ptr %"control value 49.47", align 1
  store ptr %100, ptr %99, align 1
  %101 = load ptr, ptr %previous_end, align 1
  store ptr %101, ptr %"control value 49.48", align 1
  %102 = load ptr, ptr %block, align 1
  store ptr %102, ptr %"control value 49.49", align 1
  %103 = load ptr, ptr %"control value 49.49", align 1
  store ptr %103, ptr %"control value 49.50", align 1
  %104 = load ptr, ptr %"control value 49.48", align 1
  %105 = load ptr, ptr %"control value 49.50", align 1
  %106 = icmp eq ptr %104, %105
  %107 = zext i1 %106 to i8
  store i8 %107, ptr %"control value 49.51", align 1
  %108 = load i8, ptr %"control value 49.51", align 1
  store i8 %108, ptr %adjacent, align 1
  %109 = load ptr, ptr %previous, align 1
  store ptr %109, ptr %"control value 49.52", align 1
  %110 = load ptr, ptr %"control value 49.52", align 1
  call void @tower.fn.guest_heap_merge(ptr %110)
  %111 = load i8, ptr %adjacent, align 1
  store i8 %111, ptr %"control value 49.53", align 1
  %112 = load i8, ptr %"control value 49.53", align 1
  %113 = icmp ne i8 %112, 0
  br i1 %113, label %if.body11, label %if.else12

if.else9:                                         ; preds = %loop.end
  br label %if.end10

if.end10:                                         ; preds = %if.end13, %if.else9
  %114 = load ptr, ptr %block, align 1
  store ptr %114, ptr %"control value 49.58", align 1
  %115 = load ptr, ptr %"control value 49.58", align 1
  %116 = getelementptr i8, ptr %115, i32 16
  store ptr %116, ptr %"control value 49.59", align 1
  %117 = load ptr, ptr %"control value 49.59", align 1
  store ptr %117, ptr %data1, align 1
  %118 = load ptr, ptr %data1, align 1
  store ptr %118, ptr %"control value 49.60", align 1
  %119 = load ptr, ptr %"control value 49.60", align 1
  %120 = ptrtoint ptr %119 to i32
  store i32 %120, ptr %"control value 49.61", align 1
  %121 = load ptr, ptr %block, align 1
  store ptr %121, ptr %"control value 49.62", align 1
  %122 = load ptr, ptr %"control value 49.62", align 1
  %123 = getelementptr i8, ptr %122, i32 0
  %124 = load i32, ptr %123, align 1
  store i32 %124, ptr %"control value 49.63", align 1
  %125 = load i32, ptr %"control value 49.61", align 1
  %126 = load i32, ptr %"control value 49.63", align 1
  %127 = add i32 %125, %126
  store i32 %127, ptr %"control value 49.64", align 1
  %128 = load i32, ptr %"control value 49.64", align 1
  store i32 %128, ptr %end, align 1
  %129 = load i32, ptr %end, align 1
  store i32 %129, ptr %"control value 49.65", align 1
  %130 = load ptr, ptr %heap, align 1
  store ptr %130, ptr %"control value 49.66", align 1
  %131 = load ptr, ptr %"control value 49.66", align 1
  %132 = getelementptr i8, ptr %131, i32 4
  %133 = load i32, ptr %132, align 1
  store i32 %133, ptr %"control value 49.67", align 1
  %134 = load i32, ptr %"control value 49.65", align 1
  %135 = load i32, ptr %"control value 49.67", align 1
  %136 = icmp eq i32 %134, %135
  %137 = zext i1 %136 to i8
  store i8 %137, ptr %"control value 49.68", align 1
  %138 = load i8, ptr %"control value 49.68", align 1
  %139 = icmp ne i8 %138, 0
  br i1 %139, label %if.body14, label %if.else15

if.body11:                                        ; preds = %if.body8
  store ptr %block, ptr %"control value 49.54", align 1
  %140 = load ptr, ptr %previous, align 1
  store ptr %140, ptr %"control value 49.55", align 1
  %141 = load ptr, ptr %"control value 49.54", align 1
  %142 = load ptr, ptr %"control value 49.55", align 1
  store ptr %142, ptr %141, align 1
  store ptr %link, ptr %"control value 49.56", align 1
  %143 = load ptr, ptr %previous_link, align 1
  store ptr %143, ptr %"control value 49.57", align 1
  %144 = load ptr, ptr %"control value 49.56", align 1
  %145 = load ptr, ptr %"control value 49.57", align 1
  store ptr %145, ptr %144, align 1
  br label %if.end13

if.else12:                                        ; preds = %if.body8
  br label %if.end13

if.end13:                                         ; preds = %if.else12, %if.body11
  br label %if.end10

if.body14:                                        ; preds = %if.end10
  %146 = load ptr, ptr %heap, align 1
  store ptr %146, ptr %"control value 49.69", align 1
  %147 = load ptr, ptr %"control value 49.69", align 1
  %148 = getelementptr i8, ptr %147, i32 4
  store ptr %148, ptr %"control value 49.70", align 1
  %149 = load ptr, ptr %block, align 1
  store ptr %149, ptr %"control value 49.71", align 1
  %150 = load ptr, ptr %"control value 49.71", align 1
  %151 = ptrtoint ptr %150 to i32
  store i32 %151, ptr %"control value 49.72", align 1
  %152 = load ptr, ptr %"control value 49.70", align 1
  %153 = load i32, ptr %"control value 49.72", align 1
  store i32 %153, ptr %152, align 1
  %154 = load ptr, ptr %link, align 1
  store ptr %154, ptr %"control value 49.73", align 1
  %155 = load ptr, ptr %block, align 1
  store ptr %155, ptr %"control value 49.74", align 1
  %156 = load ptr, ptr %"control value 49.74", align 1
  %157 = getelementptr i8, ptr %156, i32 4
  %158 = load ptr, ptr %157, align 1
  store ptr %158, ptr %"control value 49.75", align 1
  %159 = load ptr, ptr %"control value 49.73", align 1
  %160 = load ptr, ptr %"control value 49.75", align 1
  store ptr %160, ptr %159, align 1
  br label %if.end16

if.else15:                                        ; preds = %if.end10
  br label %if.end16

if.end16:                                         ; preds = %if.else15, %if.body14
  ret void
}

define ptr @guest_heap_reallocate(ptr %0, ptr %1, i32 %2, i32 %3) {
entry:
  %heap = alloca ptr, align 4
  %pointer = alloca ptr, align 4
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %maximum = alloca i32, align 4
  %limit = alloca i32, align 4
  %bytes = alloca i32, align 4
  %block = alloca ptr, align 4
  %result = alloca ptr, align 4
  %"control value 50.0" = alloca ptr, align 4
  %"control value 50.1" = alloca i32, align 4
  %"control value 50.2" = alloca i32, align 4
  %"control value 50.3" = alloca i32, align 4
  %"control value 50.4" = alloca i8, align 1
  %"control value 50.5" = alloca i32, align 4
  %"control value 50.6" = alloca i32, align 4
  %"control value 50.7" = alloca i32, align 4
  %"control value 50.8" = alloca i32, align 4
  %"control value 50.9" = alloca i32, align 4
  %"control value 50.10" = alloca i8, align 1
  %"control value 50.11" = alloca ptr, align 4
  %"control value 50.12" = alloca i8, align 1
  %"control value 50.13" = alloca ptr, align 4
  %"control value 50.14" = alloca i32, align 4
  %"control value 50.15" = alloca i32, align 4
  %"control value 50.16" = alloca ptr, align 4
  %"control value 50.17" = alloca i32, align 4
  %"control value 50.18" = alloca i32, align 4
  %"control value 50.19" = alloca i32, align 4
  %"control value 50.20" = alloca i32, align 4
  %"control value 50.21" = alloca i8, align 1
  %"control value 50.22" = alloca ptr, align 4
  %"control value 50.23" = alloca ptr, align 4
  %"control value 50.24" = alloca ptr, align 4
  %"control value 50.25" = alloca ptr, align 4
  %"control value 50.26" = alloca ptr, align 4
  %"control value 50.27" = alloca ptr, align 4
  %"control value 50.28" = alloca ptr, align 4
  %"control value 50.29" = alloca ptr, align 4
  %"control value 50.30" = alloca i32, align 4
  %"control value 50.31" = alloca i32, align 4
  %"control value 50.32" = alloca i8, align 1
  %"control value 50.33" = alloca ptr, align 4
  %"control value 50.34" = alloca ptr, align 4
  %"control value 50.35" = alloca i32, align 4
  %"control value 50.36" = alloca i32, align 4
  %"control value 50.37" = alloca ptr, align 4
  %"control value 50.38" = alloca ptr, align 4
  %"control value 50.39" = alloca i8, align 1
  %"control value 50.40" = alloca ptr, align 4
  %"control value 50.41" = alloca ptr, align 4
  %"control value 50.42" = alloca ptr, align 4
  %"control value 50.43" = alloca i32, align 4
  %"control value 50.44" = alloca ptr, align 4
  %"control value 50.45" = alloca ptr, align 4
  %"control value 50.46" = alloca ptr, align 4
  store ptr %0, ptr %heap, align 1
  store ptr %1, ptr %pointer, align 1
  store i32 %2, ptr %count, align 1
  store i32 %3, ptr %size, align 1
  store i32 0, ptr %maximum, align 1
  store ptr %maximum, ptr %"control value 50.0", align 1
  %4 = load ptr, ptr %"control value 50.0", align 1
  %5 = load i32, ptr %4, align 1
  store i32 %5, ptr %"control value 50.1", align 1
  %6 = load i32, ptr %"control value 50.1", align 1
  %7 = sub i32 %6, 1
  store i32 %7, ptr %"control value 50.2", align 1
  %8 = load ptr, ptr %"control value 50.0", align 1
  %9 = load i32, ptr %"control value 50.2", align 1
  store i32 %9, ptr %8, align 1
  %10 = load i32, ptr %size, align 1
  store i32 %10, ptr %"control value 50.3", align 1
  %11 = load i32, ptr %"control value 50.3", align 1
  %12 = icmp ne i32 %11, 0
  %13 = zext i1 %12 to i8
  store i8 %13, ptr %"control value 50.4", align 1
  %14 = load i8, ptr %"control value 50.4", align 1
  %15 = icmp ne i8 %14, 0
  br i1 %15, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %16 = load i32, ptr %maximum, align 1
  store i32 %16, ptr %"control value 50.5", align 1
  %17 = load i32, ptr %size, align 1
  store i32 %17, ptr %"control value 50.6", align 1
  %18 = load i32, ptr %"control value 50.5", align 1
  %19 = load i32, ptr %"control value 50.6", align 1
  %20 = icmp ne i32 %19, 0
  br i1 %20, label %valid, label %error

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.end3, %if.else
  %21 = load ptr, ptr %pointer, align 1
  store ptr %21, ptr %"control value 50.11", align 1
  %22 = load ptr, ptr %"control value 50.11", align 1
  %23 = icmp eq ptr %22, null
  %24 = zext i1 %23 to i8
  store i8 %24, ptr %"control value 50.12", align 1
  %25 = load i8, ptr %"control value 50.12", align 1
  %26 = icmp ne i8 %25, 0
  br i1 %26, label %if.body4, label %if.else5

valid:                                            ; preds = %if.body
  %27 = udiv i32 %18, %19
  store i32 %27, ptr %"control value 50.7", align 1
  %28 = load i32, ptr %"control value 50.7", align 1
  store i32 %28, ptr %limit, align 1
  %29 = load i32, ptr %count, align 1
  store i32 %29, ptr %"control value 50.8", align 1
  %30 = load i32, ptr %limit, align 1
  store i32 %30, ptr %"control value 50.9", align 1
  %31 = load i32, ptr %"control value 50.8", align 1
  %32 = load i32, ptr %"control value 50.9", align 1
  %33 = icmp ugt i32 %31, %32
  %34 = zext i1 %33 to i8
  store i8 %34, ptr %"control value 50.10", align 1
  %35 = load i8, ptr %"control value 50.10", align 1
  %36 = icmp ne i8 %35, 0
  br i1 %36, label %if.body1, label %if.else2

error:                                            ; preds = %if.body
  call void @tower_trap(ptr @77, i32 54367)
  unreachable

if.body1:                                         ; preds = %valid
  ret ptr null

if.else2:                                         ; preds = %valid
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  br label %if.end

if.body4:                                         ; preds = %if.end
  %37 = load ptr, ptr %heap, align 1
  store ptr %37, ptr %"control value 50.13", align 1
  %38 = load i32, ptr %count, align 1
  store i32 %38, ptr %"control value 50.14", align 1
  %39 = load i32, ptr %size, align 1
  store i32 %39, ptr %"control value 50.15", align 1
  %40 = load ptr, ptr %"control value 50.13", align 1
  %41 = load i32, ptr %"control value 50.14", align 1
  %42 = load i32, ptr %"control value 50.15", align 1
  %43 = call ptr @guest_heap_allocate(ptr %40, i32 %41, i32 %42) #13
  store ptr %43, ptr %"control value 50.16", align 1
  %44 = load ptr, ptr %"control value 50.16", align 1
  ret ptr %44

if.else5:                                         ; preds = %if.end
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %45 = load i32, ptr %count, align 1
  store i32 %45, ptr %"control value 50.17", align 1
  %46 = load i32, ptr %size, align 1
  store i32 %46, ptr %"control value 50.18", align 1
  %47 = load i32, ptr %"control value 50.17", align 1
  %48 = load i32, ptr %"control value 50.18", align 1
  %49 = mul i32 %47, %48
  store i32 %49, ptr %"control value 50.19", align 1
  %50 = load i32, ptr %"control value 50.19", align 1
  store i32 %50, ptr %bytes, align 1
  %51 = load i32, ptr %bytes, align 1
  store i32 %51, ptr %"control value 50.20", align 1
  %52 = load i32, ptr %"control value 50.20", align 1
  %53 = icmp eq i32 %52, 0
  %54 = zext i1 %53 to i8
  store i8 %54, ptr %"control value 50.21", align 1
  %55 = load i8, ptr %"control value 50.21", align 1
  %56 = icmp ne i8 %55, 0
  br i1 %56, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %57 = load ptr, ptr %heap, align 1
  store ptr %57, ptr %"control value 50.22", align 1
  %58 = load ptr, ptr %pointer, align 1
  store ptr %58, ptr %"control value 50.23", align 1
  %59 = load ptr, ptr %"control value 50.22", align 1
  %60 = load ptr, ptr %"control value 50.23", align 1
  call void @guest_heap_free(ptr %59, ptr %60) #14
  ret ptr null

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %61 = load ptr, ptr %pointer, align 1
  store ptr %61, ptr %"control value 50.24", align 1
  %62 = load ptr, ptr %"control value 50.24", align 1
  store ptr %62, ptr %"control value 50.25", align 1
  %63 = load ptr, ptr %"control value 50.25", align 1
  store ptr %63, ptr %block, align 1
  store ptr %block, ptr %"control value 50.26", align 1
  %64 = load ptr, ptr %"control value 50.26", align 1
  %65 = load ptr, ptr %64, align 1
  store ptr %65, ptr %"control value 50.27", align 1
  %66 = load ptr, ptr %"control value 50.27", align 1
  %67 = getelementptr i8, ptr %66, i32 -16
  store ptr %67, ptr %"control value 50.28", align 1
  %68 = load ptr, ptr %"control value 50.26", align 1
  %69 = load ptr, ptr %"control value 50.28", align 1
  store ptr %69, ptr %68, align 1
  %70 = load ptr, ptr %block, align 1
  store ptr %70, ptr %"control value 50.29", align 1
  %71 = load ptr, ptr %"control value 50.29", align 1
  %72 = getelementptr i8, ptr %71, i32 0
  %73 = load i32, ptr %72, align 1
  store i32 %73, ptr %"control value 50.30", align 1
  %74 = load i32, ptr %bytes, align 1
  store i32 %74, ptr %"control value 50.31", align 1
  %75 = load i32, ptr %"control value 50.30", align 1
  %76 = load i32, ptr %"control value 50.31", align 1
  %77 = icmp uge i32 %75, %76
  %78 = zext i1 %77 to i8
  store i8 %78, ptr %"control value 50.32", align 1
  %79 = load i8, ptr %"control value 50.32", align 1
  %80 = icmp ne i8 %79, 0
  br i1 %80, label %if.body10, label %if.else11

if.body10:                                        ; preds = %if.end9
  %81 = load ptr, ptr %pointer, align 1
  store ptr %81, ptr %"control value 50.33", align 1
  %82 = load ptr, ptr %"control value 50.33", align 1
  ret ptr %82

if.else11:                                        ; preds = %if.end9
  br label %if.end12

if.end12:                                         ; preds = %if.else11
  %83 = load ptr, ptr %heap, align 1
  store ptr %83, ptr %"control value 50.34", align 1
  %84 = load i32, ptr %count, align 1
  store i32 %84, ptr %"control value 50.35", align 1
  %85 = load i32, ptr %size, align 1
  store i32 %85, ptr %"control value 50.36", align 1
  %86 = load ptr, ptr %"control value 50.34", align 1
  %87 = load i32, ptr %"control value 50.35", align 1
  %88 = load i32, ptr %"control value 50.36", align 1
  %89 = call ptr @guest_heap_allocate(ptr %86, i32 %87, i32 %88) #13
  store ptr %89, ptr %"control value 50.37", align 1
  %90 = load ptr, ptr %"control value 50.37", align 1
  store ptr %90, ptr %result, align 1
  %91 = load ptr, ptr %result, align 1
  store ptr %91, ptr %"control value 50.38", align 1
  %92 = load ptr, ptr %"control value 50.38", align 1
  %93 = icmp ne ptr %92, null
  %94 = zext i1 %93 to i8
  store i8 %94, ptr %"control value 50.39", align 1
  %95 = load i8, ptr %"control value 50.39", align 1
  %96 = icmp ne i8 %95, 0
  br i1 %96, label %if.body13, label %if.else14

if.body13:                                        ; preds = %if.end12
  %97 = load ptr, ptr %result, align 1
  store ptr %97, ptr %"control value 50.40", align 1
  %98 = load ptr, ptr %pointer, align 1
  store ptr %98, ptr %"control value 50.41", align 1
  %99 = load ptr, ptr %block, align 1
  store ptr %99, ptr %"control value 50.42", align 1
  %100 = load ptr, ptr %"control value 50.42", align 1
  %101 = getelementptr i8, ptr %100, i32 0
  %102 = load i32, ptr %101, align 1
  store i32 %102, ptr %"control value 50.43", align 1
  %103 = load ptr, ptr %"control value 50.40", align 1
  %104 = load ptr, ptr %"control value 50.41", align 1
  %105 = load i32, ptr %"control value 50.43", align 1
  call void @llvm.memmove.p0.p0.i32(ptr align 1 %103, ptr align 1 %104, i32 %105, i1 false)
  %106 = load ptr, ptr %heap, align 1
  store ptr %106, ptr %"control value 50.44", align 1
  %107 = load ptr, ptr %pointer, align 1
  store ptr %107, ptr %"control value 50.45", align 1
  %108 = load ptr, ptr %"control value 50.44", align 1
  %109 = load ptr, ptr %"control value 50.45", align 1
  call void @guest_heap_free(ptr %108, ptr %109) #14
  br label %if.end15

if.else14:                                        ; preds = %if.end12
  br label %if.end15

if.end15:                                         ; preds = %if.else14, %if.body13
  %110 = load ptr, ptr %result, align 1
  store ptr %110, ptr %"control value 50.46", align 1
  %111 = load ptr, ptr %"control value 50.46", align 1
  ret ptr %111
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(read)
declare i32 @llvm.wasm.memory.size.i32(i32) #2

; Function Attrs: nocallback nofree nosync nounwind willreturn
declare i32 @llvm.wasm.memory.grow.i32(i32, i32) #3

define internal i32 @tower.fn.guest_wasm_pages() {
entry:
  %"control value 53.0" = alloca i32, align 4
  %0 = call i32 @llvm.wasm.memory.size.i32(i32 0) #15
  store i32 %0, ptr %"control value 53.0", align 1
  %1 = load i32, ptr %"control value 53.0", align 1
  ret i32 %1
}

define internal i32 @tower.fn.guest_wasm_limit(i32 %0) {
entry:
  %pages = alloca i32, align 4
  %limit = alloca i64, align 8
  %"control value 54.0" = alloca i32, align 4
  %"control value 54.1" = alloca i64, align 8
  %"control value 54.2" = alloca i64, align 8
  %"control value 54.3" = alloca i64, align 8
  %"control value 54.4" = alloca i8, align 1
  %"control value 54.5" = alloca ptr, align 4
  %"control value 54.6" = alloca i64, align 8
  %"control value 54.7" = alloca i32, align 4
  store i32 %0, ptr %pages, align 1
  %1 = load i32, ptr %pages, align 1
  store i32 %1, ptr %"control value 54.0", align 1
  %2 = load i32, ptr %"control value 54.0", align 1
  %3 = zext i32 %2 to i64
  store i64 %3, ptr %"control value 54.1", align 1
  %4 = load i64, ptr %"control value 54.1", align 1
  %5 = mul i64 %4, 65536
  store i64 %5, ptr %"control value 54.2", align 1
  %6 = load i64, ptr %"control value 54.2", align 1
  store i64 %6, ptr %limit, align 1
  %7 = load i64, ptr %limit, align 1
  store i64 %7, ptr %"control value 54.3", align 1
  %8 = load i64, ptr %"control value 54.3", align 1
  %9 = icmp ugt i64 %8, 4294967295
  %10 = zext i1 %9 to i8
  store i8 %10, ptr %"control value 54.4", align 1
  %11 = load i8, ptr %"control value 54.4", align 1
  %12 = icmp ne i8 %11, 0
  br i1 %12, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  store ptr %limit, ptr %"control value 54.5", align 1
  %13 = load ptr, ptr %"control value 54.5", align 1
  store i64 4294967295, ptr %13, align 1
  br label %if.end

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else, %if.body
  %14 = load i64, ptr %limit, align 1
  store i64 %14, ptr %"control value 54.6", align 1
  %15 = load i64, ptr %"control value 54.6", align 1
  %16 = icmp ule i64 %15, 4294967295
  %17 = and i1 true, %16
  br i1 %17, label %valid, label %error

valid:                                            ; preds = %if.end
  %18 = trunc i64 %15 to i32
  store i32 %18, ptr %"control value 54.7", align 1
  %19 = load i32, ptr %"control value 54.7", align 1
  ret i32 %19

error:                                            ; preds = %if.end
  call void @tower_trap(ptr @78, i32 55876)
  unreachable
}

define zeroext i8 @guest_wasm_init(ptr %0) {
entry:
  %heap = alloca ptr, align 4
  %pages = alloca i32, align 4
  %end = alloca ptr, align 4
  %"control value 55.0" = alloca i32, align 4
  %"control value 55.1" = alloca i32, align 4
  %"control value 55.2" = alloca i8, align 1
  %"control value 55.3" = alloca i32, align 4
  %"control value 55.4" = alloca i32, align 4
  %"control value 55.5" = alloca ptr, align 4
  %"control value 55.6" = alloca ptr, align 4
  %"control value 55.7" = alloca ptr, align 4
  %"control value 55.8" = alloca ptr, align 4
  %"control value 55.9" = alloca i8, align 1
  store ptr %0, ptr %heap, align 1
  %1 = call i32 @tower.fn.guest_wasm_pages()
  store i32 %1, ptr %"control value 55.0", align 1
  %2 = load i32, ptr %"control value 55.0", align 1
  store i32 %2, ptr %pages, align 1
  %3 = load i32, ptr %pages, align 1
  store i32 %3, ptr %"control value 55.1", align 1
  %4 = load i32, ptr %"control value 55.1", align 1
  %5 = icmp uge i32 %4, 65536
  %6 = zext i1 %5 to i8
  store i8 %6, ptr %"control value 55.2", align 1
  %7 = load i8, ptr %"control value 55.2", align 1
  %8 = icmp ne i8 %7, 0
  br i1 %8, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret i8 0

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %9 = load i32, ptr %pages, align 1
  store i32 %9, ptr %"control value 55.3", align 1
  %10 = load i32, ptr %"control value 55.3", align 1
  %11 = call i32 @tower.fn.guest_wasm_limit(i32 %10)
  store i32 %11, ptr %"control value 55.4", align 1
  %12 = load i32, ptr %"control value 55.4", align 1
  %13 = inttoptr i32 %12 to ptr
  store ptr %13, ptr %"control value 55.5", align 1
  %14 = load ptr, ptr %"control value 55.5", align 1
  store ptr %14, ptr %end, align 1
  %15 = load ptr, ptr %heap, align 1
  store ptr %15, ptr %"control value 55.6", align 1
  %16 = load ptr, ptr %end, align 1
  store ptr %16, ptr %"control value 55.7", align 1
  %17 = load ptr, ptr %end, align 1
  store ptr %17, ptr %"control value 55.8", align 1
  %18 = load ptr, ptr %"control value 55.6", align 1
  %19 = load ptr, ptr %"control value 55.7", align 1
  %20 = load ptr, ptr %"control value 55.8", align 1
  %21 = call zeroext i8 @guest_heap_init(ptr %18, ptr %19, ptr %20) #16
  store i8 %21, ptr %"control value 55.9", align 1
  %22 = load i8, ptr %"control value 55.9", align 1
  ret i8 %22
}

define ptr @guest_wasm_allocate(ptr %0, i32 %1, i32 %2) {
entry:
  %heap = alloca ptr, align 4
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %result = alloca ptr, align 4
  %bytes = alloca i32, align 4
  %overflow = alloca i8, align 1
  %end = alloca i64, align 8
  %pages = alloca i32, align 4
  %needed = alloca i64, align 8
  %committed = alloca i32, align 4
  %delta = alloca i32, align 4
  %previous = alloca i32, align 4
  %limit = alloca ptr, align 4
  %"control value 56.0" = alloca ptr, align 4
  %"control value 56.1" = alloca i32, align 4
  %"control value 56.2" = alloca i32, align 4
  %"control value 56.3" = alloca ptr, align 4
  %"control value 56.4" = alloca ptr, align 4
  %"control value 56.5" = alloca i8, align 1
  %"control value 56.6" = alloca ptr, align 4
  %"control value 56.7" = alloca i32, align 4
  %"control value 56.8" = alloca i32, align 4
  %"control value 56.9" = alloca i32, align 4
  %"control value 56.10" = alloca i32, align 4
  %"control value 56.11" = alloca i8, align 1
  %"control value 56.12" = alloca i8, align 1
  %"control value 56.13" = alloca ptr, align 4
  %"control value 56.14" = alloca i32, align 4
  %"control value 56.15" = alloca i64, align 8
  %"control value 56.16" = alloca i32, align 4
  %"control value 56.17" = alloca i64, align 8
  %"control value 56.18" = alloca i64, align 8
  %"control value 56.19" = alloca ptr, align 4
  %"control value 56.20" = alloca i64, align 8
  %"control value 56.21" = alloca i32, align 4
  %"control value 56.22" = alloca i64, align 8
  %"control value 56.23" = alloca i64, align 8
  %"control value 56.24" = alloca ptr, align 4
  %"control value 56.25" = alloca i64, align 8
  %"control value 56.26" = alloca i8, align 1
  %"control value 56.27" = alloca i8, align 1
  %"control value 56.28" = alloca i32, align 4
  %"control value 56.29" = alloca ptr, align 4
  %"control value 56.30" = alloca i32, align 4
  %"control value 56.31" = alloca i32, align 4
  %"control value 56.32" = alloca i32, align 4
  %"control value 56.33" = alloca i8, align 1
  %"control value 56.34" = alloca i64, align 8
  %"control value 56.35" = alloca i64, align 8
  %"control value 56.36" = alloca ptr, align 4
  %"control value 56.37" = alloca i64, align 8
  %"control value 56.38" = alloca i64, align 8
  %"control value 56.39" = alloca i64, align 8
  %"control value 56.40" = alloca i32, align 4
  %"control value 56.41" = alloca i32, align 4
  %"control value 56.42" = alloca i32, align 4
  %"control value 56.43" = alloca i32, align 4
  %"control value 56.44" = alloca i32, align 4
  %"control value 56.45" = alloca i32, align 4
  %"control value 56.46" = alloca i32, align 4
  %"control value 56.47" = alloca i32, align 4
  %"control value 56.48" = alloca i8, align 1
  %"control value 56.49" = alloca i32, align 4
  %"control value 56.50" = alloca i32, align 4
  %"control value 56.51" = alloca ptr, align 4
  %"control value 56.52" = alloca ptr, align 4
  %"control value 56.53" = alloca ptr, align 4
  %"control value 56.54" = alloca i8, align 1
  %"control value 56.55" = alloca ptr, align 4
  %"control value 56.56" = alloca i32, align 4
  %"control value 56.57" = alloca i32, align 4
  %"control value 56.58" = alloca ptr, align 4
  store ptr %0, ptr %heap, align 1
  store i32 %1, ptr %count, align 1
  store i32 %2, ptr %size, align 1
  %3 = load ptr, ptr %heap, align 1
  store ptr %3, ptr %"control value 56.0", align 1
  %4 = load i32, ptr %count, align 1
  store i32 %4, ptr %"control value 56.1", align 1
  %5 = load i32, ptr %size, align 1
  store i32 %5, ptr %"control value 56.2", align 1
  %6 = load ptr, ptr %"control value 56.0", align 1
  %7 = load i32, ptr %"control value 56.1", align 1
  %8 = load i32, ptr %"control value 56.2", align 1
  %9 = call ptr @guest_heap_allocate(ptr %6, i32 %7, i32 %8) #13
  store ptr %9, ptr %"control value 56.3", align 1
  %10 = load ptr, ptr %"control value 56.3", align 1
  store ptr %10, ptr %result, align 1
  %11 = load ptr, ptr %result, align 1
  store ptr %11, ptr %"control value 56.4", align 1
  %12 = load ptr, ptr %"control value 56.4", align 1
  %13 = icmp ne ptr %12, null
  %14 = zext i1 %13 to i8
  store i8 %14, ptr %"control value 56.5", align 1
  %15 = load i8, ptr %"control value 56.5", align 1
  %16 = icmp ne i8 %15, 0
  br i1 %16, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  %17 = load ptr, ptr %result, align 1
  store ptr %17, ptr %"control value 56.6", align 1
  %18 = load ptr, ptr %"control value 56.6", align 1
  ret ptr %18

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %19 = load i32, ptr %count, align 1
  store i32 %19, ptr %"control value 56.7", align 1
  %20 = load i32, ptr %size, align 1
  store i32 %20, ptr %"control value 56.8", align 1
  %21 = load i32, ptr %"control value 56.7", align 1
  %22 = load i32, ptr %"control value 56.8", align 1
  %23 = call i32 @tower.fn.guest_heap_request_size(i32 %21, i32 %22)
  store i32 %23, ptr %"control value 56.9", align 1
  %24 = load i32, ptr %"control value 56.9", align 1
  store i32 %24, ptr %bytes, align 1
  %25 = load i32, ptr %bytes, align 1
  store i32 %25, ptr %"control value 56.10", align 1
  %26 = load i32, ptr %"control value 56.10", align 1
  %27 = icmp eq i32 %26, 0
  %28 = zext i1 %27 to i8
  store i8 %28, ptr %"control value 56.11", align 1
  %29 = load i8, ptr %"control value 56.11", align 1
  store i8 %29, ptr %overflow, align 1
  %30 = load i8, ptr %overflow, align 1
  store i8 %30, ptr %"control value 56.12", align 1
  %31 = load i8, ptr %"control value 56.12", align 1
  %32 = icmp ne i8 %31, 0
  br i1 %32, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  ret ptr null

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %33 = load ptr, ptr %heap, align 1
  store ptr %33, ptr %"control value 56.13", align 1
  %34 = load ptr, ptr %"control value 56.13", align 1
  %35 = getelementptr i8, ptr %34, i32 4
  %36 = load i32, ptr %35, align 1
  store i32 %36, ptr %"control value 56.14", align 1
  %37 = load i32, ptr %"control value 56.14", align 1
  %38 = zext i32 %37 to i64
  store i64 %38, ptr %"control value 56.15", align 1
  store i32 16, ptr %"control value 56.16", align 1
  %39 = load i32, ptr %"control value 56.16", align 1
  %40 = zext i32 %39 to i64
  store i64 %40, ptr %"control value 56.17", align 1
  %41 = load i64, ptr %"control value 56.15", align 1
  %42 = load i64, ptr %"control value 56.17", align 1
  %43 = add i64 %41, %42
  store i64 %43, ptr %"control value 56.18", align 1
  %44 = load i64, ptr %"control value 56.18", align 1
  store i64 %44, ptr %end, align 1
  store ptr %end, ptr %"control value 56.19", align 1
  %45 = load i64, ptr %end, align 1
  store i64 %45, ptr %"control value 56.20", align 1
  %46 = load i32, ptr %bytes, align 1
  store i32 %46, ptr %"control value 56.21", align 1
  %47 = load i32, ptr %"control value 56.21", align 1
  %48 = zext i32 %47 to i64
  store i64 %48, ptr %"control value 56.22", align 1
  %49 = load i64, ptr %"control value 56.20", align 1
  %50 = load i64, ptr %"control value 56.22", align 1
  %51 = add i64 %49, %50
  store i64 %51, ptr %"control value 56.23", align 1
  %52 = load ptr, ptr %"control value 56.19", align 1
  %53 = load i64, ptr %"control value 56.23", align 1
  store i64 %53, ptr %52, align 1
  store ptr %overflow, ptr %"control value 56.24", align 1
  %54 = load i64, ptr %end, align 1
  store i64 %54, ptr %"control value 56.25", align 1
  %55 = load i64, ptr %"control value 56.25", align 1
  %56 = icmp ugt i64 %55, 4294967295
  %57 = zext i1 %56 to i8
  store i8 %57, ptr %"control value 56.26", align 1
  %58 = load ptr, ptr %"control value 56.24", align 1
  %59 = load i8, ptr %"control value 56.26", align 1
  store i8 %59, ptr %58, align 1
  %60 = load i8, ptr %overflow, align 1
  store i8 %60, ptr %"control value 56.27", align 1
  %61 = load i8, ptr %"control value 56.27", align 1
  %62 = icmp ne i8 %61, 0
  br i1 %62, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  ret ptr null

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %63 = call i32 @tower.fn.guest_wasm_pages()
  store i32 %63, ptr %"control value 56.28", align 1
  %64 = load i32, ptr %"control value 56.28", align 1
  store i32 %64, ptr %pages, align 1
  %65 = load ptr, ptr %heap, align 1
  store ptr %65, ptr %"control value 56.29", align 1
  %66 = load ptr, ptr %"control value 56.29", align 1
  %67 = getelementptr i8, ptr %66, i32 8
  %68 = load i32, ptr %67, align 1
  store i32 %68, ptr %"control value 56.30", align 1
  %69 = load i32, ptr %pages, align 1
  store i32 %69, ptr %"control value 56.31", align 1
  %70 = load i32, ptr %"control value 56.31", align 1
  %71 = call i32 @tower.fn.guest_wasm_limit(i32 %70)
  store i32 %71, ptr %"control value 56.32", align 1
  %72 = load i32, ptr %"control value 56.30", align 1
  %73 = load i32, ptr %"control value 56.32", align 1
  %74 = icmp ne i32 %72, %73
  %75 = zext i1 %74 to i8
  store i8 %75, ptr %"control value 56.33", align 1
  %76 = load i8, ptr %"control value 56.33", align 1
  %77 = icmp ne i8 %76, 0
  br i1 %77, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  ret ptr null

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %78 = load i64, ptr %end, align 1
  store i64 %78, ptr %"control value 56.34", align 1
  %79 = load i64, ptr %"control value 56.34", align 1
  %80 = add i64 %79, 65535
  store i64 %80, ptr %"control value 56.35", align 1
  %81 = load i64, ptr %"control value 56.35", align 1
  store i64 %81, ptr %needed, align 1
  store ptr %needed, ptr %"control value 56.36", align 1
  %82 = load i64, ptr %needed, align 1
  store i64 %82, ptr %"control value 56.37", align 1
  %83 = load i64, ptr %"control value 56.37", align 1
  br i1 true, label %valid, label %error

valid:                                            ; preds = %if.end9
  %84 = udiv i64 %83, 65536
  store i64 %84, ptr %"control value 56.38", align 1
  %85 = load ptr, ptr %"control value 56.36", align 1
  %86 = load i64, ptr %"control value 56.38", align 1
  store i64 %86, ptr %85, align 1
  %87 = load i64, ptr %needed, align 1
  store i64 %87, ptr %"control value 56.39", align 1
  %88 = load i64, ptr %"control value 56.39", align 1
  %89 = icmp ule i64 %88, 4294967295
  %90 = and i1 true, %89
  br i1 %90, label %valid10, label %error11

error:                                            ; preds = %if.end9
  call void @tower_trap(ptr @79, i32 56340)
  unreachable

valid10:                                          ; preds = %valid
  %91 = trunc i64 %88 to i32
  store i32 %91, ptr %"control value 56.40", align 1
  %92 = load i32, ptr %"control value 56.40", align 1
  store i32 %92, ptr %committed, align 1
  %93 = load i32, ptr %committed, align 1
  store i32 %93, ptr %"control value 56.41", align 1
  %94 = load i32, ptr %pages, align 1
  store i32 %94, ptr %"control value 56.42", align 1
  %95 = load i32, ptr %"control value 56.41", align 1
  %96 = load i32, ptr %"control value 56.42", align 1
  %97 = sub i32 %95, %96
  store i32 %97, ptr %"control value 56.43", align 1
  %98 = load i32, ptr %"control value 56.43", align 1
  store i32 %98, ptr %delta, align 1
  %99 = load i32, ptr %delta, align 1
  store i32 %99, ptr %"control value 56.44", align 1
  %100 = load i32, ptr %"control value 56.44", align 1
  %101 = call i32 @llvm.wasm.memory.grow.i32(i32 0, i32 %100) #17
  store i32 %101, ptr %"control value 56.45", align 1
  %102 = load i32, ptr %"control value 56.45", align 1
  store i32 %102, ptr %previous, align 1
  %103 = load i32, ptr %previous, align 1
  store i32 %103, ptr %"control value 56.46", align 1
  %104 = load i32, ptr %pages, align 1
  store i32 %104, ptr %"control value 56.47", align 1
  %105 = load i32, ptr %"control value 56.46", align 1
  %106 = load i32, ptr %"control value 56.47", align 1
  %107 = icmp ne i32 %105, %106
  %108 = zext i1 %107 to i8
  store i8 %108, ptr %"control value 56.48", align 1
  %109 = load i8, ptr %"control value 56.48", align 1
  %110 = icmp ne i8 %109, 0
  br i1 %110, label %if.body12, label %if.else13

error11:                                          ; preds = %valid
  call void @tower_trap(ptr @80, i32 56340)
  unreachable

if.body12:                                        ; preds = %valid10
  ret ptr null

if.else13:                                        ; preds = %valid10
  br label %if.end14

if.end14:                                         ; preds = %if.else13
  %111 = load i32, ptr %committed, align 1
  store i32 %111, ptr %"control value 56.49", align 1
  %112 = load i32, ptr %"control value 56.49", align 1
  %113 = call i32 @tower.fn.guest_wasm_limit(i32 %112)
  store i32 %113, ptr %"control value 56.50", align 1
  %114 = load i32, ptr %"control value 56.50", align 1
  %115 = inttoptr i32 %114 to ptr
  store ptr %115, ptr %"control value 56.51", align 1
  %116 = load ptr, ptr %"control value 56.51", align 1
  store ptr %116, ptr %limit, align 1
  %117 = load ptr, ptr %heap, align 1
  store ptr %117, ptr %"control value 56.52", align 1
  %118 = load ptr, ptr %limit, align 1
  store ptr %118, ptr %"control value 56.53", align 1
  %119 = load ptr, ptr %"control value 56.52", align 1
  %120 = load ptr, ptr %"control value 56.53", align 1
  %121 = call zeroext i8 @guest_heap_extend(ptr %119, ptr %120) #18
  store i8 %121, ptr %"control value 56.54", align 1
  %122 = load ptr, ptr %heap, align 1
  store ptr %122, ptr %"control value 56.55", align 1
  %123 = load i32, ptr %count, align 1
  store i32 %123, ptr %"control value 56.56", align 1
  %124 = load i32, ptr %size, align 1
  store i32 %124, ptr %"control value 56.57", align 1
  %125 = load ptr, ptr %"control value 56.55", align 1
  %126 = load i32, ptr %"control value 56.56", align 1
  %127 = load i32, ptr %"control value 56.57", align 1
  %128 = call ptr @guest_heap_allocate(ptr %125, i32 %126, i32 %127) #13
  store ptr %128, ptr %"control value 56.58", align 1
  %129 = load ptr, ptr %"control value 56.58", align 1
  ret ptr %129
}

define ptr @guest_wasm_reallocate(ptr %0, ptr %1, i32 %2, i32 %3) {
entry:
  %heap = alloca ptr, align 4
  %pointer = alloca ptr, align 4
  %count = alloca i32, align 4
  %size = alloca i32, align 4
  %requested = alloca i32, align 4
  %bytes = alloca i32, align 4
  %block = alloca ptr, align 4
  %result = alloca ptr, align 4
  %"control value 57.0" = alloca i32, align 4
  %"control value 57.1" = alloca i32, align 4
  %"control value 57.2" = alloca i32, align 4
  %"control value 57.3" = alloca i32, align 4
  %"control value 57.4" = alloca i8, align 1
  %"control value 57.5" = alloca ptr, align 4
  %"control value 57.6" = alloca i8, align 1
  %"control value 57.7" = alloca ptr, align 4
  %"control value 57.8" = alloca i32, align 4
  %"control value 57.9" = alloca i32, align 4
  %"control value 57.10" = alloca ptr, align 4
  %"control value 57.11" = alloca i32, align 4
  %"control value 57.12" = alloca i32, align 4
  %"control value 57.13" = alloca i32, align 4
  %"control value 57.14" = alloca i32, align 4
  %"control value 57.15" = alloca i8, align 1
  %"control value 57.16" = alloca ptr, align 4
  %"control value 57.17" = alloca ptr, align 4
  %"control value 57.18" = alloca ptr, align 4
  %"control value 57.19" = alloca ptr, align 4
  %"control value 57.20" = alloca ptr, align 4
  %"control value 57.21" = alloca ptr, align 4
  %"control value 57.22" = alloca ptr, align 4
  %"control value 57.23" = alloca ptr, align 4
  %"control value 57.24" = alloca i32, align 4
  %"control value 57.25" = alloca i32, align 4
  %"control value 57.26" = alloca i8, align 1
  %"control value 57.27" = alloca ptr, align 4
  %"control value 57.28" = alloca ptr, align 4
  %"control value 57.29" = alloca i32, align 4
  %"control value 57.30" = alloca i32, align 4
  %"control value 57.31" = alloca ptr, align 4
  %"control value 57.32" = alloca ptr, align 4
  %"control value 57.33" = alloca i8, align 1
  %"control value 57.34" = alloca ptr, align 4
  %"control value 57.35" = alloca ptr, align 4
  %"control value 57.36" = alloca ptr, align 4
  %"control value 57.37" = alloca i32, align 4
  %"control value 57.38" = alloca ptr, align 4
  %"control value 57.39" = alloca ptr, align 4
  %"control value 57.40" = alloca ptr, align 4
  store ptr %0, ptr %heap, align 1
  store ptr %1, ptr %pointer, align 1
  store i32 %2, ptr %count, align 1
  store i32 %3, ptr %size, align 1
  %4 = load i32, ptr %count, align 1
  store i32 %4, ptr %"control value 57.0", align 1
  %5 = load i32, ptr %size, align 1
  store i32 %5, ptr %"control value 57.1", align 1
  %6 = load i32, ptr %"control value 57.0", align 1
  %7 = load i32, ptr %"control value 57.1", align 1
  %8 = call i32 @tower.fn.guest_heap_request_size(i32 %6, i32 %7)
  store i32 %8, ptr %"control value 57.2", align 1
  %9 = load i32, ptr %"control value 57.2", align 1
  store i32 %9, ptr %requested, align 1
  %10 = load i32, ptr %requested, align 1
  store i32 %10, ptr %"control value 57.3", align 1
  %11 = load i32, ptr %"control value 57.3", align 1
  %12 = icmp eq i32 %11, 0
  %13 = zext i1 %12 to i8
  store i8 %13, ptr %"control value 57.4", align 1
  %14 = load i8, ptr %"control value 57.4", align 1
  %15 = icmp ne i8 %14, 0
  br i1 %15, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %16 = load ptr, ptr %pointer, align 1
  store ptr %16, ptr %"control value 57.5", align 1
  %17 = load ptr, ptr %"control value 57.5", align 1
  %18 = icmp eq ptr %17, null
  %19 = zext i1 %18 to i8
  store i8 %19, ptr %"control value 57.6", align 1
  %20 = load i8, ptr %"control value 57.6", align 1
  %21 = icmp ne i8 %20, 0
  br i1 %21, label %if.body1, label %if.else2

if.body1:                                         ; preds = %if.end
  %22 = load ptr, ptr %heap, align 1
  store ptr %22, ptr %"control value 57.7", align 1
  %23 = load i32, ptr %count, align 1
  store i32 %23, ptr %"control value 57.8", align 1
  %24 = load i32, ptr %size, align 1
  store i32 %24, ptr %"control value 57.9", align 1
  %25 = load ptr, ptr %"control value 57.7", align 1
  %26 = load i32, ptr %"control value 57.8", align 1
  %27 = load i32, ptr %"control value 57.9", align 1
  %28 = call ptr @guest_wasm_allocate(ptr %25, i32 %26, i32 %27) #19
  store ptr %28, ptr %"control value 57.10", align 1
  %29 = load ptr, ptr %"control value 57.10", align 1
  ret ptr %29

if.else2:                                         ; preds = %if.end
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %30 = load i32, ptr %count, align 1
  store i32 %30, ptr %"control value 57.11", align 1
  %31 = load i32, ptr %size, align 1
  store i32 %31, ptr %"control value 57.12", align 1
  %32 = load i32, ptr %"control value 57.11", align 1
  %33 = load i32, ptr %"control value 57.12", align 1
  %34 = mul i32 %32, %33
  store i32 %34, ptr %"control value 57.13", align 1
  %35 = load i32, ptr %"control value 57.13", align 1
  store i32 %35, ptr %bytes, align 1
  %36 = load i32, ptr %bytes, align 1
  store i32 %36, ptr %"control value 57.14", align 1
  %37 = load i32, ptr %"control value 57.14", align 1
  %38 = icmp eq i32 %37, 0
  %39 = zext i1 %38 to i8
  store i8 %39, ptr %"control value 57.15", align 1
  %40 = load i8, ptr %"control value 57.15", align 1
  %41 = icmp ne i8 %40, 0
  br i1 %41, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  %42 = load ptr, ptr %heap, align 1
  store ptr %42, ptr %"control value 57.16", align 1
  %43 = load ptr, ptr %pointer, align 1
  store ptr %43, ptr %"control value 57.17", align 1
  %44 = load ptr, ptr %"control value 57.16", align 1
  %45 = load ptr, ptr %"control value 57.17", align 1
  call void @guest_heap_free(ptr %44, ptr %45) #14
  ret ptr null

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  %46 = load ptr, ptr %pointer, align 1
  store ptr %46, ptr %"control value 57.18", align 1
  %47 = load ptr, ptr %"control value 57.18", align 1
  store ptr %47, ptr %"control value 57.19", align 1
  %48 = load ptr, ptr %"control value 57.19", align 1
  store ptr %48, ptr %block, align 1
  store ptr %block, ptr %"control value 57.20", align 1
  %49 = load ptr, ptr %"control value 57.20", align 1
  %50 = load ptr, ptr %49, align 1
  store ptr %50, ptr %"control value 57.21", align 1
  %51 = load ptr, ptr %"control value 57.21", align 1
  %52 = getelementptr i8, ptr %51, i32 -16
  store ptr %52, ptr %"control value 57.22", align 1
  %53 = load ptr, ptr %"control value 57.20", align 1
  %54 = load ptr, ptr %"control value 57.22", align 1
  store ptr %54, ptr %53, align 1
  %55 = load ptr, ptr %block, align 1
  store ptr %55, ptr %"control value 57.23", align 1
  %56 = load ptr, ptr %"control value 57.23", align 1
  %57 = getelementptr i8, ptr %56, i32 0
  %58 = load i32, ptr %57, align 1
  store i32 %58, ptr %"control value 57.24", align 1
  %59 = load i32, ptr %bytes, align 1
  store i32 %59, ptr %"control value 57.25", align 1
  %60 = load i32, ptr %"control value 57.24", align 1
  %61 = load i32, ptr %"control value 57.25", align 1
  %62 = icmp uge i32 %60, %61
  %63 = zext i1 %62 to i8
  store i8 %63, ptr %"control value 57.26", align 1
  %64 = load i8, ptr %"control value 57.26", align 1
  %65 = icmp ne i8 %64, 0
  br i1 %65, label %if.body7, label %if.else8

if.body7:                                         ; preds = %if.end6
  %66 = load ptr, ptr %pointer, align 1
  store ptr %66, ptr %"control value 57.27", align 1
  %67 = load ptr, ptr %"control value 57.27", align 1
  ret ptr %67

if.else8:                                         ; preds = %if.end6
  br label %if.end9

if.end9:                                          ; preds = %if.else8
  %68 = load ptr, ptr %heap, align 1
  store ptr %68, ptr %"control value 57.28", align 1
  %69 = load i32, ptr %count, align 1
  store i32 %69, ptr %"control value 57.29", align 1
  %70 = load i32, ptr %size, align 1
  store i32 %70, ptr %"control value 57.30", align 1
  %71 = load ptr, ptr %"control value 57.28", align 1
  %72 = load i32, ptr %"control value 57.29", align 1
  %73 = load i32, ptr %"control value 57.30", align 1
  %74 = call ptr @guest_wasm_allocate(ptr %71, i32 %72, i32 %73) #19
  store ptr %74, ptr %"control value 57.31", align 1
  %75 = load ptr, ptr %"control value 57.31", align 1
  store ptr %75, ptr %result, align 1
  %76 = load ptr, ptr %result, align 1
  store ptr %76, ptr %"control value 57.32", align 1
  %77 = load ptr, ptr %"control value 57.32", align 1
  %78 = icmp ne ptr %77, null
  %79 = zext i1 %78 to i8
  store i8 %79, ptr %"control value 57.33", align 1
  %80 = load i8, ptr %"control value 57.33", align 1
  %81 = icmp ne i8 %80, 0
  br i1 %81, label %if.body10, label %if.else11

if.body10:                                        ; preds = %if.end9
  %82 = load ptr, ptr %result, align 1
  store ptr %82, ptr %"control value 57.34", align 1
  %83 = load ptr, ptr %pointer, align 1
  store ptr %83, ptr %"control value 57.35", align 1
  %84 = load ptr, ptr %block, align 1
  store ptr %84, ptr %"control value 57.36", align 1
  %85 = load ptr, ptr %"control value 57.36", align 1
  %86 = getelementptr i8, ptr %85, i32 0
  %87 = load i32, ptr %86, align 1
  store i32 %87, ptr %"control value 57.37", align 1
  %88 = load ptr, ptr %"control value 57.34", align 1
  %89 = load ptr, ptr %"control value 57.35", align 1
  %90 = load i32, ptr %"control value 57.37", align 1
  call void @llvm.memmove.p0.p0.i32(ptr align 1 %88, ptr align 1 %89, i32 %90, i1 false)
  %91 = load ptr, ptr %heap, align 1
  store ptr %91, ptr %"control value 57.38", align 1
  %92 = load ptr, ptr %pointer, align 1
  store ptr %92, ptr %"control value 57.39", align 1
  %93 = load ptr, ptr %"control value 57.38", align 1
  %94 = load ptr, ptr %"control value 57.39", align 1
  call void @guest_heap_free(ptr %93, ptr %94) #14
  br label %if.end12

if.else11:                                        ; preds = %if.end9
  br label %if.end12

if.end12:                                         ; preds = %if.else11, %if.body10
  %95 = load ptr, ptr %result, align 1
  store ptr %95, ptr %"control value 57.40", align 1
  %96 = load ptr, ptr %"control value 57.40", align 1
  ret ptr %96
}

define ptr @guest_wasm_context() #4 {
entry:
  ret ptr @tower.runtime.wasm.heap
}

define ptr @guest_wasm_heap_base() #5 {
entry:
  ret ptr @__heap_base
}

define internal ptr @tower.fn.guest_wasm_runtime_heap() {
entry:
  %heap = alloca ptr, align 4
  %limit = alloca ptr, align 4
  %"control value 60.0" = alloca ptr, align 4
  %"control value 60.1" = alloca ptr, align 4
  %"control value 60.2" = alloca i32, align 4
  %"control value 60.3" = alloca i8, align 1
  %"control value 60.4" = alloca i32, align 4
  %"control value 60.5" = alloca i8, align 1
  %"control value 60.6" = alloca i8, align 1
  %"control value 60.7" = alloca i32, align 4
  %"control value 60.8" = alloca i32, align 4
  %"control value 60.9" = alloca ptr, align 4
  %"control value 60.10" = alloca ptr, align 4
  %"control value 60.11" = alloca ptr, align 4
  %"control value 60.12" = alloca ptr, align 4
  %"control value 60.13" = alloca i8, align 1
  %"control value 60.14" = alloca i8, align 1
  %"control value 60.15" = alloca ptr, align 4
  %0 = call ptr @guest_wasm_context() #4
  store ptr %0, ptr %"control value 60.0", align 1
  %1 = load ptr, ptr %"control value 60.0", align 1
  store ptr %1, ptr %heap, align 1
  %2 = load ptr, ptr %heap, align 1
  store ptr %2, ptr %"control value 60.1", align 1
  %3 = load ptr, ptr %"control value 60.1", align 1
  %4 = getelementptr i8, ptr %3, i32 4
  %5 = load i32, ptr %4, align 1
  store i32 %5, ptr %"control value 60.2", align 1
  %6 = load i32, ptr %"control value 60.2", align 1
  %7 = icmp eq i32 %6, 0
  %8 = zext i1 %7 to i8
  store i8 %8, ptr %"control value 60.3", align 1
  %9 = load i8, ptr %"control value 60.3", align 1
  %10 = icmp ne i8 %9, 0
  br i1 %10, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  store i32 12, ptr %"control value 60.4", align 1
  %11 = load i32, ptr %"control value 60.4", align 1
  %12 = icmp eq i32 %11, 12
  %13 = zext i1 %12 to i8
  store i8 %13, ptr %"control value 60.5", align 1
  %14 = load i8, ptr %"control value 60.5", align 1
  %15 = icmp eq i8 0, %14
  %16 = zext i1 %15 to i8
  store i8 %16, ptr %"control value 60.6", align 1
  %17 = load i8, ptr %"control value 60.6", align 1
  %18 = icmp ne i8 %17, 0
  br i1 %18, label %if.body1, label %if.else2

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.end6, %if.else
  %19 = load ptr, ptr %heap, align 1
  store ptr %19, ptr %"control value 60.15", align 1
  %20 = load ptr, ptr %"control value 60.15", align 1
  ret ptr %20

if.body1:                                         ; preds = %if.body
  ret ptr null

if.else2:                                         ; preds = %if.body
  br label %if.end3

if.end3:                                          ; preds = %if.else2
  %21 = call i32 @tower.fn.guest_wasm_pages()
  store i32 %21, ptr %"control value 60.7", align 1
  %22 = load i32, ptr %"control value 60.7", align 1
  %23 = call i32 @tower.fn.guest_wasm_limit(i32 %22)
  store i32 %23, ptr %"control value 60.8", align 1
  %24 = load i32, ptr %"control value 60.8", align 1
  %25 = inttoptr i32 %24 to ptr
  store ptr %25, ptr %"control value 60.9", align 1
  %26 = load ptr, ptr %"control value 60.9", align 1
  store ptr %26, ptr %limit, align 1
  %27 = load ptr, ptr %heap, align 1
  store ptr %27, ptr %"control value 60.10", align 1
  %28 = call ptr @guest_wasm_heap_base() #5
  store ptr %28, ptr %"control value 60.11", align 1
  %29 = load ptr, ptr %limit, align 1
  store ptr %29, ptr %"control value 60.12", align 1
  %30 = load ptr, ptr %"control value 60.10", align 1
  %31 = load ptr, ptr %"control value 60.11", align 1
  %32 = load ptr, ptr %"control value 60.12", align 1
  %33 = call zeroext i8 @guest_heap_init(ptr %30, ptr %31, ptr %32) #16
  store i8 %33, ptr %"control value 60.13", align 1
  %34 = load i8, ptr %"control value 60.13", align 1
  %35 = icmp eq i8 0, %34
  %36 = zext i1 %35 to i8
  store i8 %36, ptr %"control value 60.14", align 1
  %37 = load i8, ptr %"control value 60.14", align 1
  %38 = icmp ne i8 %37, 0
  br i1 %38, label %if.body4, label %if.else5

if.body4:                                         ; preds = %if.end3
  ret ptr null

if.else5:                                         ; preds = %if.end3
  br label %if.end6

if.end6:                                          ; preds = %if.else5
  br label %if.end
}

define ptr @malloc(i32 %0) {
entry:
  %bytes = alloca i32, align 4
  %heap = alloca ptr, align 4
  %"control value 61.0" = alloca ptr, align 4
  %"control value 61.1" = alloca ptr, align 4
  %"control value 61.2" = alloca i8, align 1
  %"control value 61.3" = alloca ptr, align 4
  %"control value 61.4" = alloca i32, align 4
  %"control value 61.5" = alloca ptr, align 4
  store i32 %0, ptr %bytes, align 1
  %1 = call ptr @tower.fn.guest_wasm_runtime_heap()
  store ptr %1, ptr %"control value 61.0", align 1
  %2 = load ptr, ptr %"control value 61.0", align 1
  store ptr %2, ptr %heap, align 1
  %3 = load ptr, ptr %heap, align 1
  store ptr %3, ptr %"control value 61.1", align 1
  %4 = load ptr, ptr %"control value 61.1", align 1
  %5 = icmp eq ptr %4, null
  %6 = zext i1 %5 to i8
  store i8 %6, ptr %"control value 61.2", align 1
  %7 = load i8, ptr %"control value 61.2", align 1
  %8 = icmp ne i8 %7, 0
  br i1 %8, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %9 = load ptr, ptr %heap, align 1
  store ptr %9, ptr %"control value 61.3", align 1
  %10 = load i32, ptr %bytes, align 1
  store i32 %10, ptr %"control value 61.4", align 1
  %11 = load ptr, ptr %"control value 61.3", align 1
  %12 = load i32, ptr %"control value 61.4", align 1
  %13 = call ptr @guest_wasm_allocate(ptr %11, i32 %12, i32 1) #19
  store ptr %13, ptr %"control value 61.5", align 1
  %14 = load ptr, ptr %"control value 61.5", align 1
  ret ptr %14
}

define ptr @realloc(ptr %0, i32 %1) {
entry:
  %pointer = alloca ptr, align 4
  %bytes = alloca i32, align 4
  %heap = alloca ptr, align 4
  %"control value 62.0" = alloca ptr, align 4
  %"control value 62.1" = alloca ptr, align 4
  %"control value 62.2" = alloca i8, align 1
  %"control value 62.3" = alloca ptr, align 4
  %"control value 62.4" = alloca ptr, align 4
  %"control value 62.5" = alloca i32, align 4
  %"control value 62.6" = alloca ptr, align 4
  store ptr %0, ptr %pointer, align 1
  store i32 %1, ptr %bytes, align 1
  %2 = call ptr @tower.fn.guest_wasm_runtime_heap()
  store ptr %2, ptr %"control value 62.0", align 1
  %3 = load ptr, ptr %"control value 62.0", align 1
  store ptr %3, ptr %heap, align 1
  %4 = load ptr, ptr %heap, align 1
  store ptr %4, ptr %"control value 62.1", align 1
  %5 = load ptr, ptr %"control value 62.1", align 1
  %6 = icmp eq ptr %5, null
  %7 = zext i1 %6 to i8
  store i8 %7, ptr %"control value 62.2", align 1
  %8 = load i8, ptr %"control value 62.2", align 1
  %9 = icmp ne i8 %8, 0
  br i1 %9, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret ptr null

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %10 = load ptr, ptr %heap, align 1
  store ptr %10, ptr %"control value 62.3", align 1
  %11 = load ptr, ptr %pointer, align 1
  store ptr %11, ptr %"control value 62.4", align 1
  %12 = load i32, ptr %bytes, align 1
  store i32 %12, ptr %"control value 62.5", align 1
  %13 = load ptr, ptr %"control value 62.3", align 1
  %14 = load ptr, ptr %"control value 62.4", align 1
  %15 = load i32, ptr %"control value 62.5", align 1
  %16 = call ptr @guest_wasm_reallocate(ptr %13, ptr %14, i32 %15, i32 1) #20
  store ptr %16, ptr %"control value 62.6", align 1
  %17 = load ptr, ptr %"control value 62.6", align 1
  ret ptr %17
}

define void @free(ptr %0) {
entry:
  %pointer = alloca ptr, align 4
  %"control value 63.0" = alloca ptr, align 4
  %"control value 63.1" = alloca i8, align 1
  %"control value 63.2" = alloca ptr, align 4
  %"control value 63.3" = alloca ptr, align 4
  store ptr %0, ptr %pointer, align 1
  %1 = load ptr, ptr %pointer, align 1
  store ptr %1, ptr %"control value 63.0", align 1
  %2 = load ptr, ptr %"control value 63.0", align 1
  %3 = icmp eq ptr %2, null
  %4 = zext i1 %3 to i8
  store i8 %4, ptr %"control value 63.1", align 1
  %5 = load i8, ptr %"control value 63.1", align 1
  %6 = icmp ne i8 %5, 0
  br i1 %6, label %if.body, label %if.else

if.body:                                          ; preds = %entry
  ret void

if.else:                                          ; preds = %entry
  br label %if.end

if.end:                                           ; preds = %if.else
  %7 = call ptr @guest_wasm_context() #4
  store ptr %7, ptr %"control value 63.2", align 1
  %8 = load ptr, ptr %pointer, align 1
  store ptr %8, ptr %"control value 63.3", align 1
  %9 = load ptr, ptr %"control value 63.2", align 1
  %10 = load ptr, ptr %"control value 63.3", align 1
  call void @guest_heap_free(ptr %9, ptr %10) #14
  ret void
}

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i32(ptr nocapture writeonly, i8, i32, i1 immarg) #6

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memmove.p0.p0.i32(ptr nocapture writeonly, ptr nocapture readonly, i32, i1 immarg) #7

attributes #0 = { "wasm-import-module"="tower" "wasm-import-name"="trap" }
attributes #1 = { "wasm-import-module"="tower" "wasm-import-name"="print" }
attributes #2 = { nocallback nofree nosync nounwind willreturn memory(read) }
attributes #3 = { nocallback nofree nosync nounwind willreturn }
attributes #4 = { "wasm-import-module"="env" "wasm-import-name"="guest_wasm_context" }
attributes #5 = { "wasm-import-module"="env" "wasm-import-name"="guest_wasm_heap_base" }
attributes #6 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #7 = { nocallback nofree nounwind willreturn memory(argmem: readwrite) }
attributes #8 = { "wasm-import-module"="env" "wasm-import-name"="guest_runtime_output" }
attributes #9 = { "wasm-export-name"="guest_host_allocate" }
attributes #10 = { "wasm-export-name"="guest_host_reallocate" }
attributes #11 = { "wasm-export-name"="guest_host_free" }
attributes #12 = { "wasm-export-name"="guest_runtime_copy" }
attributes #13 = { "wasm-export-name"="guest_heap_allocate" }
attributes #14 = { "wasm-export-name"="guest_heap_free" }
attributes #15 = { nocallback nofree nosync nounwind willreturn memory(read) "wasm-import-module"="env" "wasm-import-name"="llvm.wasm.memory.size.i32" }
attributes #16 = { "wasm-export-name"="guest_heap_init" }
attributes #17 = { nocallback nofree nosync nounwind willreturn "wasm-import-module"="env" "wasm-import-name"="llvm.wasm.memory.grow.i32" }
attributes #18 = { "wasm-export-name"="guest_heap_extend" }
attributes #19 = { "wasm-export-name"="guest_wasm_allocate" }
attributes #20 = { "wasm-export-name"="guest_wasm_reallocate" }
