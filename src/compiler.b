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
/* LEXER */
/* READS ONE CHAR (HANDLING B'S '*' ESCAPES) AND ADVANCES seek */
read_b_char() {
    extrn seek, b_char, printf, exit;
    auto c;
    if(b_char(seek, 0) == 42) { /* '*' */
        seek = seek + 1;
        if(b_char(seek, 0) == 0) { printf("Unterminated escape sequence*n"); exit(1); }
        c = b_char(seek, 0);
        seek = seek + 1;

        if(c == '0') return('*0');
        if(c == 'e') return(4); /* B EOT (0x04) */
        if(c == '(') return('{');
        if(c == ')') return('}');
        if(c == 't') return('*t');
        if(c == 'n') return('*n');
        if(c == 'r') return('*r');
        return(c); /* **, *', *", ETC */
    }
    c = b_char(seek, 0);
    seek = seek + 1;
    return(c);
}

tokenize() {
    extrn seek, tok_val, tok_str, str_buf, str_len;
    extrn MAX_IDENT, MAX_STR;
    extrn TOK_EOF, TOK_ERROR, TOK_AUTO, TOK_EXTRN, TOK_RETURN;
    extrn TOK_IDENT, TOK_NUM, TOK_EQ, TOK_NEQ, TOK_LE, TOK_GE;
    extrn TOK_IF, TOK_ELSE, TOK_WHILE;
    extrn TOK_COMMA, TOK_SEMICOLON, TOK_LPAREN, TOK_RPAREN;
    extrn TOK_LBRACE, TOK_RBRACE, TOK_LBRACK, TOK_RBRACK;
    extrn TOK_EQUALS, TOK_PLUS, TOK_MINUS, TOK_STAR, TOK_SLASH;
    extrn TOK_PERCENT, TOK_LT, TOK_GT, TOK_NOT, TOK_OR, TOK_AND;
    extrn TOK_SQT, TOK_STR;
    extrn b_char, b_lchar, read_b_char, strncmp, strlen, printf, exit;
    auto word, c, c1, i, chars, skipping, in_comment;

    skipping = 1;
    while(skipping) {
        c = b_char(seek, 0);
        while(c == 32 | c == 9 | c == 10 | c == 11 | c == 12 | c == 13) { /* WHITESPACE */
            seek = seek + 1;
            c = b_char(seek, 0);
        }
        if(c == 47) {
            if(b_char(seek, 1) == 42) { /* SKIP OPENING /* */
                seek = seek + 2;
                in_comment = 1;
                while(in_comment) {
                    c = b_char(seek, 0);
                    if(c == 0) { in_comment = 0; }
                    else if(c == 42) {
                        if(b_char(seek, 1) == 47) { in_comment = 0; }
                        else { seek = seek + 1; }
                    }
                    else { seek = seek + 1; }
                }
                if(b_char(seek, 0) == 0) { printf("Unterminated comment*n"); exit(1); }
                seek = seek + 2; /* SKIP CLOSING */
            }
            else { skipping = 0; }
        }
        else { skipping = 0; }
    }

    c = b_char(seek, 0);
    if(c == 0) { word = TOK_EOF; } /* END OF STRING */

    /* NUMBERS */
    else if(c >= 48 & c <= 57) { /* '0'..'9' */
        tok_val = 0;
        while(c >= 48 & c <= 57) {
            tok_val = tok_val * 10 + (c - 48);
            seek = seek + 1;
            c = b_char(seek, 0);
        }
        word = TOK_NUM;
    }

    /* LETTERS IN ASCII */
    else if((c >= 97 & c <= 122) | (c >= 65 & c <= 90) | c == 95) { /* 'a'..'z', 'A'..'Z', '_' */
        i = 0;
        while((c >= 97 & c <= 122) | (c >= 65 & c <= 90) | (c >= 48 & c <= 57) | c == 95) {
            if(i < MAX_IDENT - 1) {
                b_lchar(tok_str, i, c);
                i = i + 1;
            }
            seek = seek + 1;
            c = b_char(seek, 0);
        }
        b_lchar(tok_str, i, 0); /* '*0' */

        /* KEYWORDS */
        if(strncmp(tok_str, "auto", strlen("auto") + 1) == 0) { word = TOK_AUTO; }
        else if(strncmp(tok_str, "extrn", strlen("extrn") + 1) == 0) { word = TOK_EXTRN; }
        else if(strncmp(tok_str, "return", strlen("return") + 1) == 0) { word = TOK_RETURN; }
        else if(strncmp(tok_str, "if", strlen("if") + 1) == 0) { word = TOK_IF; }
        else if(strncmp(tok_str, "else", strlen("else") + 1) == 0) { word = TOK_ELSE; }
        else if(strncmp(tok_str, "while", strlen("while") + 1) == 0) { word = TOK_WHILE; }

        /* ELSE IDENTIFIER */
        else { word = TOK_IDENT; }
    }

    /* PUNCTUATORS */
    else if(c == 44) { word = TOK_COMMA; seek = seek + 1; } /* ',' */
    else if(c == 59) { word = TOK_SEMICOLON; seek = seek + 1; } /* ';' */
    else if(c == 40) { word = TOK_LPAREN; seek = seek + 1; } /* '(' */
    else if(c == 41) { word = TOK_RPAREN; seek = seek + 1; } /* ')' */
    else if(c == 123) { word = TOK_LBRACE; seek = seek + 1; } /* '{' */
    else if(c == 125) { word = TOK_RBRACE; seek = seek + 1; } /* '}' */
    else if(c == 91) { word = TOK_LBRACK; seek = seek + 1; } /* '[' */
    else if(c == 93) { word = TOK_RBRACK; seek = seek + 1; } /* ']' */

    /* CHARACTER CONSTANTS (UP TO 8 CHARS PER 64-BIT WORD) */
    else if(c == 39) { /* '*'' */
        seek = seek + 1;
        tok_val = 0;
        chars = 0;
        c = b_char(seek, 0);
        while(c != 39 & c != 0) {
            if(chars >= 8) { printf("Character constant too long*n"); exit(1); }
            tok_val = tok_val * 256 + read_b_char();
            chars = chars + 1;
            c = b_char(seek, 0);
        }
        if(b_char(seek, 0) != 39) { printf("Unterminated character constant*n"); exit(1); }
        if(chars == 0) { printf("Empty character constant*n"); exit(1); }
        seek = seek + 1;
        word = TOK_SQT;
    }

    /* STRING LITERALS */
    else if(c == 34) { /* '"' */
        seek = seek + 1;
        str_len = 0;
        c = b_char(seek, 0);
        while(c != 34 & c != 0) {
            c1 = read_b_char();
            if(str_len >= MAX_STR - 1) { printf("String literal too long*n"); exit(1); }
            b_lchar(str_buf, str_len, c1);
            str_len = str_len + 1;
            c = b_char(seek, 0);
        }
        if(b_char(seek, 0) != 34) { printf("Unterminated string literal*n"); exit(1); }
        b_lchar(str_buf, str_len, 0); /* '*0' */
        seek = seek + 1;
        word = TOK_STR;
    }

    /* ARITHMETIC OPERATORS */
    else if(c == 43) { word = TOK_PLUS; seek = seek + 1; } /* '+' */
    else if(c == 45) { word = TOK_MINUS; seek = seek + 1; } /* '-' */
    else if(c == 42) { word = TOK_STAR; seek = seek + 1; } /* '*' */
    else if(c == 47) { word = TOK_SLASH; seek = seek + 1; } /* '/' */
    else if(c == 37) { word = TOK_PERCENT; seek = seek + 1; } /* '%' */

    /* ASSIGNMENT AND COMPARISON OPERATORS */
    else if(c == 61) { /* '=' */
        if(b_char(seek, 1) == 61) { word = TOK_EQ; seek = seek + 2; }
        else { word = TOK_EQUALS; seek = seek + 1; }
    }
    else if(c == 33) { /* '!' */
        if(b_char(seek, 1) == 61) { word = TOK_NEQ; seek = seek + 2; }
        else { word = TOK_NOT; seek = seek + 1; }
    }
    else if(c == 60) { /* '<' */
        if(b_char(seek, 1) == 61) { word = TOK_LE; seek = seek + 2; }
        else { word = TOK_LT; seek = seek + 1; }
    }
    else if(c == 62) { /* '>' */
        if(b_char(seek, 1) == 61) { word = TOK_GE; seek = seek + 2; }
        else { word = TOK_GT; seek = seek + 1; }
    }

    /* LOGICAL OPERATORS */
    else if(c == 124) { word = TOK_OR; seek = seek + 1; } /* '|' */
    else if(c == 38) { word = TOK_AND; seek = seek + 1; } /* '&' */

    /* ELSE EVERYTHING THAT IS NOT ABOVE IS ERROR */
    else {
        word = TOK_ERROR;
        seek = seek + 1;
        while((b_char(seek, 0) & 192) == 128) { seek = seek + 1; } /* SKIP UTF-8 CONTINUATION BYTES (0xC0, 0x80) */ 
    }

    return(word);
}

next_token() { extrn tok; tok = tokenize(); }

/* -------------------------------------------------- */
/* SYMBOL TABLE & SEMANTIC HELPERS */
/* USES CURRENT tok_str AS VARIABLE NAME */
add_var(is_extrn) {
    extrn var_count, var_names, var_is_extrn, var_offset, auto_count;
    extrn tok_str, MAX_IDENT, MAX_VARS;
    extrn strncmp, strncpy, b_lchar, printf, exit;
    auto i, slot;

    i = 0;
    while(i < var_count) {
        slot = var_names + i * MAX_IDENT; /* 64 BYTES PER NAME */
        if (strncmp(slot, tok_str, MAX_IDENT - 1) == 0) {
            printf("Duplicated variable '%s'*n", tok_str); exit(1);
        }
        i = i + 1;
    }

    if (var_count >= MAX_VARS) { printf("Too many variables*n"); exit(1); }

    slot = var_names + var_count * MAX_IDENT;
    strncpy(slot, tok_str, MAX_IDENT - 1);
    b_lchar(slot, MAX_IDENT - 1, 0); /* '\0' */

    /* EXTRN: NO STACK SLOT, AUTO: 8 BYTES BELOW FRAME POINTER (COUNTED BY AUTO_COUNT) */
    var_is_extrn[var_count] = is_extrn;
    if (is_extrn) { var_offset[var_count] = 0;
    } else {
        if (auto_count >= MAX_VARS) { printf("Too many local stack slots*n"); exit(1); }
        auto_count = auto_count + 1;
        var_offset[var_count] = -auto_count * 8;
    }
    var_count = var_count + 1;
}

find_var_idx(name) {
    extrn var_count, var_names, strncmp, strlen, printf, exit, MAX_IDENT;
    auto i, slot;

    i = 0;
    while (i < var_count) {
        slot = var_names + i * MAX_IDENT;
        if (strncmp(slot, name, strlen(name) + 1) == 0) { return(i); }
        i = i + 1;
    }
    printf("Unknown variable '%s'*n", name); exit(1);
}

clear_stack() { /* DOES NOT CLEAR THE MEMORY */
    extrn var_count, auto_count, stack_depth;
    var_count = 0;
    auto_count = 0;
    stack_depth = 0; 
}

new_label() {
    extrn label_id;
    auto id;
    id = label_id;
    label_id = label_id + 1;
    return(id);
}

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

    if(strlen(asm_path) + strlen(out_path) + 16 >= 512) { printf("Path too long*n"); exit(1); }
    sprintf(cmd, "gcc *"%s*" -o *"%s*"", asm_path, out_path);
    if(system(cmd) != 0) { printf("Assembler/Linker failed*n"); exit(1); }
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