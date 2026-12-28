param(
    [string]$Compiler = (Join-Path $PSScriptRoot "..\build\bc.exe")
)

$testsDir = $PSScriptRoot
$workDir  = Join-Path $PSScriptRoot "..\build\_tmp"

if (-not (Test-Path $Compiler)) { Write-Host "Not found: $Compiler" -ForegroundColor Red; exit 1 }
$compilerPath = (Resolve-Path $Compiler).Path

$tests = [ordered]@{
    "01_return.b" = 42
    "02_extrn.b" = 10
    "03_auto.b" = 42
    "04_extrn_assign.b" = 5
    "05_assign_var.b" = 6
    "06_sub.b" = 64
    "07_add_sub.b" = 13
    "08_mul.b" = 12
    "09_precedence.b" = 14
    "10_div.b" = 5
    "11_mod.b" = 2
    "12_div_mod_prec.b" = 14
    "13_eq.b" = 1
    "14_neq.b" = 0
    "15_lt.b" = 1
    "16_le.b" = 1
    "17_gt.b" = 0
    "18_ge.b" = 1
    "19_cmp_auto.b" = 42
    "20_block.b" = 7
    "21_if_true.b" = 5
    "22_if_false.b" = 9
    "23_if_cmp.b" = 1
    "24_if_block.b" = 8
    "25_else.b" = 2
    "26_else_if_chain.b" = 3
    "27_nested_if.b" = 6
    "28_while_sum.b" = 10
    "29_while_zero.b" = 3
    "30_while_nested.b" = 12
    "31_comments.b" = 15
    "32_func_no_args.b" = 42
    "33_func_one_arg.b" = 21
    "34_func_four_args.b" = 30
    "35_func_stmt_call.b" = 17
    "36_func_nested_calls.b" = 30
    "37_recursion_fact.b" = 120
    "38_recursion_fib.b" = 55
    "39_parens.b" = 20
    "40_unary_minus.b" = 14
    "41_logical_not.b" = 2
    "42_bitwise_and.b" = 4
    "43_bitwise_or.b" = 7
    "44_and_or_precedence.b" = 6
    "45_cmp_and_or_prec.b" = 1
    "46_combined_expr.b" = 15
    "47_char_literal.b" = 90
    "48_char_multibyte.b" = 131
    "49_char_escapes.b" = 199
    "50_string_strlen.b" = 11
    "51_string_escapes.b" = 12
    "52_string_printf.b" = 9
    "53_auto_multi.b" = 30
    "54_auto_multi_and_params.b" = 25
    "55_extrn_multi.b" = 37
    "56_extrn_funcs_multi.b" = 9
    "57_empty_return.b" = 17
    "58_empty_return_loop.b" = 6
    "59_ptr_read_write.b" = 60
    "60_ptr_swap.b" = 113
    "61_ptr_double.b" = 67
    "62_ptr_global.b" = 50
    "63_ptr_expr_rhs.b" = 27
    "64_vec_auto.b" = 54
    "65_vec_global.b" = 45
    "66_vec_expr_index.b" = 37
    "67_vec_pass_to_func.b" = 30
    "68_vec_elem_addr.b" = 55
    "69_vec_of_ptrs.b" = 60
    "70_byte_helpers.b" = 70
    "71_quicksort.b" = 119
    "72_mini_lexer_eval.b" = 81
    "73_symbol_table.b" = 105
    "74_linked_list_heap.b" = 100
    "75_file_io_roundtrip.b" = 131
    "76_func_many_args.b" = 118
    "77_octal_and_dots.b" = 149
    "78_bitwise_shifts.b" = 113
    "79_indirect_calls.b" = 114
    "80_ternary.b" = 121
    "81_assign_expr.b" = 113
    "82_expr_and_empty_stmt.b" = 44
    "83_inc_dec.b" = 165
    "84_compound_assign.b" = 127
    "85_break_continue.b" = 86
    "86_goto_labels.b" = 83
    "87_switch_case.b" = 122
    "88_global_inits.b" = 117
    "89_global_vec_inits.b" = 126
    "90_func_and_auto_compat.b" = 128
}

$passed = 0
$failed = 0

New-Item -ItemType Directory -Force -Path $workDir | Out-Null
Push-Location $workDir
try {
    foreach ($name in $tests.Keys) {
        $expected = $tests[$name]
        $path = Join-Path $testsDir $name

        Remove-Item out.s, out.exe -ErrorAction SilentlyContinue

        if (-not (Test-Path $path)) {
            Write-Host "SKIP  $name (file not found)" -ForegroundColor Yellow
            continue
        }

        & $compilerPath $path 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path out.exe)) {
            Write-Host "FAIL  $name (compilation failed)" -ForegroundColor Red
            $failed++
            continue
        }

        & .\out.exe
        $actual = $LASTEXITCODE

        if ($actual -eq $expected) {
            Write-Host "PASS  $name" -ForegroundColor Green
            $passed++
        } else {
            Write-Host "FAIL  $name (expected $expected, got $actual)" -ForegroundColor Red
            $failed++
        }
    }
}
finally {
    Pop-Location
    Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "Passed: $passed, Failed: $failed"
if ($failed -gt 0) { exit 1 }