/* -------------------------------------------------- */
/* CONSTANTS & LIMITS (GLOBAL WORDS) */
MAX_IDENT 64; /* INCLUDING '*0' */
MAX_VARS 256;
MAX_STR 4096;

/* -------------------------------------------------- */
/* TOKEN DEFINITIONS */
TOK_EOF 0;
TOK_ERROR 999; /* OUTSIDE ASCII RANGE, NO COLLISION */

/* MULTI-CHAR TOKENS (0..255 RESERVED FOR SINGLE-CHAR ASCII) */
TOK_AUTO 256;
TOK_EXTRN 257;
TOK_RETURN 258;
TOK_IDENT 259;
TOK_NUM 260;
TOK_EQ 261; /* == */
TOK_NEQ 262; /* != */
TOK_LE 263; /* <= */
TOK_GE 264; /* >= */
TOK_IF 265;
TOK_ELSE 266;
TOK_WHILE 267;

/* SINGLE-CHAR TOKENS (ASCII CODES) */
TOK_COMMA 44; /* ',' */
TOK_SEMICOLON 59; /* ';' */
TOK_LPAREN 40; /* '(' */
TOK_RPAREN 41; /* ')' */
TOK_LBRACE 123; /* '{' */
TOK_RBRACE 125; /* '}' */
TOK_LBRACK 91; /* '[' */
TOK_RBRACK 93; /* ']' */
TOK_EQUALS 61; /* '=' */
TOK_PLUS 43; /* '+' */
TOK_MINUS 45; /* '-' */
TOK_STAR 42; /* '*' */
TOK_SLASH 47; /* '/' */
TOK_PERCENT 37; /* '%' */
TOK_LT 60; /* '<' */
TOK_GT 62; /* '>' */
TOK_NOT 33; /* '!' */
TOK_OR 124; /* '|' */
TOK_AND 38; /* '&' */
TOK_SQT 39; /* '*'' */
TOK_STR 34; /* '"' */

/* -------------------------------------------------- */
/* LEXER STATE */
seek 0;
tok 0;
tok_val 0; /* ONLY ON TOK_NUM AND TOK_SQT */
tok_str[8]; /* MAX_IDENT - ONLY VALID ON TOK_IDENT */
str_buf[512]; /* MAX_STR - ONLY VALID ON TOK_STR */
str_len 0;
tok_name_buf[2];

/* -------------------------------------------------- */
/* SYMBOL TABLE & SEMANTIC HELPERS */
var_is_extrn[256]; /* MAX_VARS */
var_names[2048]; /* MAX_VARS * (MAX_IDENT / 8) PACKED 8B/WORD (16384B) */
var_offset[256]; /* MAX_VARS */
var_count 0;
auto_count 0;
label_id 0;
stack_depth 0; /* TRACKS 8B PUSHES FOR 16B %rsp ALIGNMENT IN CALLS */

/* -------------------------------------------------- */
/* PARSER & CODE GENERATION */
out 0; /* OUTPUT ASM FILE HANDLE */
return_lbl 0; /* EPILOGUE TARGET FOR ALL RETURNS IN CURRENT FUNCTION */


/* -------------------------------------------------- */
/* FILE I/O & ASSEMBLER DRIVER */
read_file(path) {
    extrn fopen, fseek, ftell, malloc, fread, fclose;
    extrn printf, exit, b_lchar;
    auto f, size, buff, i;

    f = fopen(path, "rb");
    if(!f) { printf("Cannot open %s*n", path); exit(1); }

    fseek(f, 0, 2); /* SEEK_END */
    size = ftell(f);
    if(size < 0) { printf("Cannot read size of %s*n", path); exit(1); }
    fseek(f, 0, 0); /* SEEK_SET */

    buff = malloc(size + 1);
    if(!buff) { printf("Out of memory*n"); exit(1); }

    i = fread(buff, 1, size, f);
    b_lchar(buff, i, 0); /* LEXER NEEDS END OF STRING */
    fclose(f);

    return(buff);
}

compile_asm(asm_path, out_path) {
    extrn strlen, sprintf, system, printf, exit;
    auto cmd[64]; /* 512 BYTES */

    if(strlen(asm_path) + strlen(out_path) + 16 >= 512) {
        printf("Path too long*n"); exit(1);
    }
    sprintf(cmd, "gcc *"%s*" -o *"%s*"", asm_path, out_path);
    if(system(cmd) != 0) {
        printf("Assembler/Linker failed*n"); exit(1);
    }
}

/* -------------------------------------------------- */
/* MAIN */
main(argc, argv) {
    extrn seek, out;
    extrn fopen, fclose, free, printf;
    auto src;

    if(argc < 2) { printf("Usage: %s file.b*n", argv[0]); return(1); }

    src = read_file(argv[1]);
    seek = src;

    out = fopen("out.s", "w");
    if(!out) { printf("Cannot open out.s*n"); return(1); }
    /* parse_program(); */

    fclose(out);
    /* compile_asm("out.s", "out.exe"); */
    free(src);

    return(0);
}