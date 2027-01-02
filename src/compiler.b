/* -------------------------------------------------- */
/* CONSTANTS & LIMITS (GLOBAL WORDS) */
MAX_IDENT 64; /* INCLUDING '*0' */
MAX_VARS 256;
MAX_STR 4096;
MAX_LOOP 64;
MAX_LABELS 64;
MAX_SWITCH 16;
MAX_CASES 256;
MAX_INPUTS 64;
MAX_CMD 4096;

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
TOK_SHL 268; /* << */
TOK_SHR 269; /* >> */
TOK_INC 270; /* ++ */
TOK_DEC 271; /* -- */
TOK_APLUS 272; /* =+ */
TOK_AMINUS 273; /* =- */
TOK_ASTAR 274; /* =* */
TOK_ASLASH 275; /* =/ */
TOK_APERCENT 276; /* =% */
TOK_AAND 277; /* =& */
TOK_AOR 278; /* =| */
TOK_ASHL 279; /* =<< */
TOK_ASHR 280; /* =>> */
TOK_AEQ 281; /* === */
TOK_ANEQ 282; /* =!= */
TOK_ALT 283; /* =< */
TOK_ALE 284; /* =<= */
TOK_AGT 285; /* => */
TOK_AGE 286; /* =>= */
TOK_BREAK 287;
TOK_CONTINUE 288;
TOK_GOTO 289;
TOK_SWITCH 290;
TOK_CASE 291;
TOK_DEFAULT 292;
TOK_AXOR 293;  /* '=^' */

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
TOK_QMARK 63; /* '?' */
TOK_COLON 58; /* ':' */
TOK_CARET 94; /* '^' */
TOK_TILDE 126; /* '~' */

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
lbl_names[512]; /* MAX_LABELS * (MAX_IDENT / 8) PACKED 8B/WORD */
lbl_ids[64]; /* MAX_LABELS */
lbl_defined[64]; /* MAX_LABELS */
lbl_count 0;

/* -------------------------------------------------- */
/* PARSER & CODE GENERATION */
out 0; /* OUTPUT ASM FILE HANDLE */
return_lbl 0; /* EPILOGUE TARGET FOR ALL RETURNS IN CURRENT FUNCTION */
sym_buf[16]; /* MANGLED ASM SYMBOL BUFFER (128B) */
break_stack[64]; /* MAX_LOOP */
break_depth 0;
cont_stack[64]; /* MAX_LOOP */
cont_depth 0;
case_vals[256]; /* MAX_CASES */
case_lbls[256]; /* MAX_CASES */
case_count 0;
sw_case_start[16]; /* MAX_SWITCH */
sw_default_lbl[16]; /* MAX_SWITCH: -1 IF NO DEFAULT */
sw_depth 0;
in_files[64]; /* MAX_INPUTS: INPUT FILE PATH POINTERS */
cmd_buf[512]; /* MAX_CMD (4096B) GCC COMMAND BUFFER */
out_name_buf[64]; /* 512B DEFAULT OUTPUT PATH BUFFER */
tmp_name_buf[16]; /* 128B TEMP ASM FILENAME BUFFER */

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
    extrn TOK_EOF, TOK_ERROR, TOK_AUTO, TOK_EXTRN, TOK_RETURN, TOK_BREAK, TOK_CONTINUE, TOK_GOTO;
    extrn TOK_SWITCH, TOK_CASE, TOK_DEFAULT;
    extrn TOK_IDENT, TOK_NUM, TOK_EQ, TOK_NEQ, TOK_LE, TOK_GE, TOK_INC, TOK_DEC, TOK_CARET, TOK_TILDE;
    extrn TOK_IF, TOK_ELSE, TOK_WHILE;
    extrn TOK_COMMA, TOK_SEMICOLON, TOK_QMARK, TOK_COLON, TOK_LPAREN, TOK_RPAREN;
    extrn TOK_LBRACE, TOK_RBRACE, TOK_LBRACK, TOK_RBRACK;
    extrn TOK_EQUALS, TOK_PLUS, TOK_MINUS, TOK_STAR, TOK_SLASH;
    extrn TOK_PERCENT, TOK_LT, TOK_GT, TOK_NOT, TOK_OR, TOK_AND;
    extrn TOK_SQT, TOK_STR;
    extrn TOK_SHL, TOK_SHR;
    extrn TOK_APLUS, TOK_AMINUS, TOK_ASTAR, TOK_ASLASH, TOK_APERCENT, TOK_AAND, TOK_AOR, TOK_AXOR;
    extrn TOK_ASHL, TOK_ASHR, TOK_AEQ, TOK_ANEQ, TOK_ALT, TOK_ALE, TOK_AGT, TOK_AGE;
    extrn b_char, b_lchar, read_b_char, strncmp, strlen, printf, exit;
    auto word, c, c1, c2, i, chars, skipping, in_comment, base, max_digit;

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

    /* NUMBERS (DECIMAL OR OCTAL IF LEADING 0) */
    else if(c >= 48 & c <= 57) { /* '0'..'9' */
        tok_val = 0;
        base = 10;
        max_digit = 57; /* 9 */
        if(c == 48) { base = 8; max_digit = 55; } /* OCTAL '0'..'7' */
        while(c >= 48 & c <= max_digit) {
            tok_val = tok_val * base + (c - 48);
            seek = seek + 1;
            c = b_char(seek, 0);
        }
        if(base == 8 & (c == 56 | c == 57)) { printf("Invalid octal digit '%c'*n", c); exit(1); } /* 8 OR 9 IN OCTAL */
        word = TOK_NUM;
    }

    /* LETTERS IN ASCII */
    else if((c >= 97 & c <= 122) | (c >= 65 & c <= 90) | c == 95 | c == 46 ) { /* 'a'..'z', 'A'..'Z', '_' '.' */
        i = 0;
        while((c >= 97 & c <= 122) | (c >= 65 & c <= 90) | (c >= 48 & c <= 57) | c == 95 | c == 46 ) {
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
        else if(strncmp(tok_str, "break", strlen("break") + 1) == 0) { word = TOK_BREAK; }
        else if(strncmp(tok_str, "continue", strlen("continue") + 1) == 0) { word = TOK_CONTINUE; }
        else if(strncmp(tok_str, "goto", strlen("goto") + 1) == 0) { word = TOK_GOTO; }
        else if(strncmp(tok_str, "switch", strlen("switch") + 1) == 0) { word = TOK_SWITCH;}
        else if(strncmp(tok_str, "case", strlen("case") + 1) == 0) { word = TOK_CASE;}
        else if(strncmp(tok_str, "default", strlen("default") + 1) == 0) { word = TOK_DEFAULT;}

        /* ELSE IDENTIFIER */
        else { word = TOK_IDENT; }
    }

    /* PUNCTUATORS */
    else if(c == 44) { word = TOK_COMMA; seek = seek + 1; } /* ',' */
    else if(c == 59) { word = TOK_SEMICOLON; seek = seek + 1; } /* ';' */
    else if(c == 63) { word = TOK_QMARK; seek = seek + 1; } /* '?' */
    else if(c == 58) { word = TOK_COLON; seek = seek + 1; } /* ':' */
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
    else if(c == 43) { /* '+' OR '++' */
        if(b_char(seek, 1) == 43) { word = TOK_INC; seek = seek + 2; }
        else { word = TOK_PLUS; seek = seek + 1; }
    } 
    else if(c == 45) { /* '-' OR '--' */
        if(b_char(seek, 1) == 45) { word = TOK_DEC; seek = seek + 2; }
        else { word = TOK_MINUS; seek = seek + 1; }
    } 
    else if(c == 42) { word = TOK_STAR; seek = seek + 1; } /* '*' */
    else if(c == 47) { word = TOK_SLASH; seek = seek + 1; } /* '/' */
    else if(c == 37) { word = TOK_PERCENT; seek = seek + 1; } /* '%' */

    /* ASSIGNMENT AND COMPARISON OPERATORS AND BITWISE SHIFT OPERATORS */
    else if(c == 61) { /* '=', '==', AND B COMPOUND ASSIGNMENTS */
        c1 = b_char(seek, 1);
        c2 = 0;
        if(c1 != 0) { c2 = b_char(seek, 2); }

        if(c1 == 61) {
            if(c2 == 61) { word = TOK_AEQ; seek = seek + 3; } /* === */
            else { word = TOK_EQ; seek = seek + 2; } /* == */
        }
        else if(c1 == 33 & c2 == 61) { word = TOK_ANEQ; seek = seek + 3; } /* =!= (LEAVES x=!y AS = !) */
        else if(c1 == 60) {
            if(c2 == 60) { word = TOK_ASHL; seek = seek + 3; } /* =<< */
            else if(c2 == 61) { word = TOK_ALE; seek = seek + 3; } /* =<= */
            else { word = TOK_ALT; seek = seek + 2; } /* =< */
        }
        else if(c1 == 62) {
            if(c2 == 62) { word = TOK_ASHR; seek = seek + 3; } /* =>> */
            else if(c2 == 61) { word = TOK_AGE; seek = seek + 3; } /* =>= */
            else { word = TOK_AGT; seek = seek + 2; } /* => */
        }
        else if(c1 == 43) { word = TOK_APLUS; seek = seek + 2; } /* =+ */
        else if(c1 == 45) { word = TOK_AMINUS; seek = seek + 2; } /* =- */
        else if(c1 == 42) { word = TOK_ASTAR; seek = seek + 2; } /* =* */
        else if(c1 == 47) { word = TOK_ASLASH; seek = seek + 2; } /* =/ */
        else if(c1 == 37) { word = TOK_APERCENT; seek = seek + 2; } /* =% */
        else if(c1 == 38) { word = TOK_AAND; seek = seek + 2; } /* =& */
        else if(c1 == 124) { word = TOK_AOR; seek = seek + 2; } /* =| */
        else if(c1 == 94) { word = TOK_AXOR; seek = seek + 2; } /* =^ */
        else { word = TOK_EQUALS; seek = seek + 1; } /* = */
    }
    else if(c == 33) { /* '!' */
        if(b_char(seek, 1) == 61) { word = TOK_NEQ; seek = seek + 2; }
        else { word = TOK_NOT; seek = seek + 1; }
    }
    else if(c == 60) { /* '<' */
        if(b_char(seek, 1) == 61) { word = TOK_LE; seek = seek + 2; }
        else if(b_char(seek, 1) == 60) { word = TOK_SHL; seek = seek + 2; }
        else { word = TOK_LT; seek = seek + 1; }
    }
    else if(c == 62) { /* '>' */
        if(b_char(seek, 1) == 61) { word = TOK_GE; seek = seek + 2; }
        else if(b_char(seek, 1) == 62) { word = TOK_SHR; seek = seek + 2; }
        else { word = TOK_GT; seek = seek + 1; }
    }

    /* BITWISE & ADDRESS-OF OPERATORS */
    else if(c == 124) { word = TOK_OR; seek = seek + 1; } /* '|' */
    else if(c == 38) { word = TOK_AND; seek = seek + 1; } /* '&' */
    else if(c == 94) { word = TOK_CARET; seek = seek + 1; } /* '^' */
    else if(c == 126) { word = TOK_TILDE; seek = seek + 1; } /* '~' */

    /* ELSE EVERYTHING THAT IS NOT ABOVE IS ERROR */
    else {
        word = TOK_ERROR;
        seek = seek + 1;
        while((b_char(seek, 0) & 192) == 128) { seek = seek + 1; } /* SKIP UTF-8 CONTINUATION BYTES (0xC0, 0x80) */ 
    }

    return(word);
}

next_token() { extrn tok; tok = tokenize(); }

/* LOOKS AHEAD PAST WHITESPACE/COMMENTS FROM seek WITHOUT MODIFYING LEXER STATE */
peek_char() {
    extrn seek, b_char;
    auto p, c, skipping, in_comment;

    p = seek;
    skipping = 1;
    while (skipping) {
        c = b_char(p, 0);
        while (c == 32 | c == 9 | c == 10 | c == 11 | c == 12 | c == 13) {
            p = p + 1; c = b_char(p, 0);
        }
        if (c == 47) {
            if (b_char(p, 1) == 42) {
                p = p + 2; in_comment = 1;
                while (in_comment) {
                    c = b_char(p, 0);
                    if (c == 0) { in_comment = 0; }
                    else if (c == 42) {
                        if (b_char(p, 1) == 47) { in_comment = 0; p = p + 2; }
                        else { p = p + 1; }
                    }
                    else { p = p + 1; }
                }
            } else { skipping = 0; }
        } else { skipping = 0; }
    }
    return(b_char(p, 0));
}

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
    b_lchar(slot, MAX_IDENT - 1, 0); /* '*0' */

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

/* RETURNS VARIABLE INDEX OR -1 IF NOT DECLARED */
find_var_idx(name) {
    extrn var_count, var_names, strncmp, strlen, MAX_IDENT;
    auto i, slot;

    i = 0;
    while (i < var_count) {
        slot = var_names + i * MAX_IDENT;
        if (strncmp(slot, name, strlen(name) + 1) == 0) { return(i); }
        i = i + 1;
    }
    return(-1);
}

/* RETURNS LOCAL/PARAM INDEX OR -1 (DISTINGUISHES INDIRECT VS DIRECT CALLS) */
find_local_idx(name) {
    extrn var_count, var_names, var_is_extrn, MAX_IDENT, strncmp;
    auto i;
    i = 0;
    while (i < var_count) {
        if (var_is_extrn[i] == 0) {
            if (strncmp(var_names + i * MAX_IDENT, name, MAX_IDENT) == 0) { return(i); }
        }
        i = i + 1;
    }
    return(-1);
}

clear_stack() { /* DOES NOT CLEAR THE MEMORY */
    extrn var_count, auto_count, stack_depth, break_depth, cont_depth, lbl_count, sw_depth, case_count;
    var_count = 0;
    auto_count = 0;
    stack_depth = 0; 
    break_depth = 0;
    cont_depth = 0;
    lbl_count = 0;
    sw_depth = 0;
    case_count = 0;
}

new_label() {
    extrn label_id;
    auto id;
    id = label_id;
    label_id = label_id + 1;
    return(id);
}

/* RETURNS LABEL INDEX, RESERVING A NEW ASM LABEL ID ON FIRST REFERENCE */
find_or_add_label(name) {
    extrn lbl_count, lbl_names, lbl_ids, lbl_defined, MAX_LABELS, MAX_IDENT;
    extrn strncmp, strncpy, b_lchar, new_label, printf, exit;
    auto i, slot;

    i = 0;
    while (i < lbl_count) {
        slot = lbl_names + i * MAX_IDENT;
        if (strncmp(slot, name, MAX_IDENT - 1) == 0) { return(i); }
        i = i + 1;
    }

    if (lbl_count >= MAX_LABELS) { printf("Too many labels*n"); exit(1); }

    slot = lbl_names + lbl_count * MAX_IDENT;
    strncpy(slot, name, MAX_IDENT - 1);
    b_lchar(slot, MAX_IDENT - 1, 0); /* '*0' */
    lbl_ids[lbl_count] = new_label();
    lbl_defined[lbl_count] = 0;
    lbl_count = lbl_count + 1;
    return(lbl_count - 1);
}

check_labels() {
    extrn lbl_count, lbl_defined, lbl_names, MAX_IDENT, printf, exit;
    auto i;

    i = 0;
    while (i < lbl_count) {
        if (lbl_defined[i] == 0) {
            printf("Undefined label or variable '%s'*n", lbl_names + i * MAX_IDENT); exit(1);
        }
        i = i + 1;
    }
}

/* REGISTERS A CASE VALUE FOR THE INNERMOST SWITCH AND RETURNS ITS ASM LABEL ID */
add_case(val) {
    extrn sw_depth, sw_case_start, case_count, case_vals, case_lbls, MAX_CASES;
    extrn new_label, printf, exit;
    auto i, lbl;

    if(sw_depth == 0) { printf("case outside switch*n"); exit(1); }
    i = sw_case_start[sw_depth - 1];
    while(i < case_count) {
        if(case_vals[i] == val) { printf("Duplicate case value %lld*n", val); exit(1); }
        i = i + 1;
    }
    if(case_count >= MAX_CASES) { printf("Too many switch cases*n"); exit(1); }

    lbl = new_label();
    case_vals[case_count] = val;
    case_lbls[case_count] = lbl;
    case_count = case_count + 1;
    return(lbl);
}

/* -------------------------------------------------- */
/* PARSER & CODE GENERATION */
/* PREFIX LEADING '.' WITH _b_ TO AVOID GAS LOCATION COUNTER / .L* COLLISIONS */
asm_sym(name) { 
    extrn sym_buf, b_char, sprintf;

    if (b_char(name, 0) == 46) { /* STARTS WITH '.' */
        sprintf(sym_buf, "_b_%s", name);
        return(sym_buf);
    }
    return(name);
}

emit_push(reg) {
    extrn out, fprintf, stack_depth;
    fprintf(out, "*tpushq %s*n", reg);
    stack_depth = stack_depth + 1;
}

emit_pop(reg) { 
    extrn out, fprintf, stack_depth;
    fprintf(out, "*tpopq %s*n", reg);
    stack_depth = stack_depth - 1;
}

emit_rvalue(is_lval) {
    extrn out, fprintf;
    if (is_lval) { fprintf(out, "*tmovq (%%rax), %%rax*n"); }
}

tok_name(t) {
    extrn tok_name_buf, b_lchar;
    extrn TOK_EOF, TOK_ERROR, TOK_AUTO, TOK_EXTRN, TOK_RETURN, TOK_SWITCH, TOK_CASE, TOK_DEFAULT;
    extrn TOK_IDENT, TOK_NUM, TOK_EQ, TOK_NEQ, TOK_LE, TOK_GE, TOK_SHL, TOK_SHR, TOK_INC, TOK_DEC;
    extrn TOK_APLUS, TOK_AMINUS, TOK_ASTAR, TOK_ASLASH, TOK_APERCENT, TOK_AAND, TOK_AOR, TOK_AXOR;
    extrn TOK_ASHL, TOK_ASHR, TOK_AEQ, TOK_ANEQ, TOK_ALT, TOK_ALE, TOK_AGT, TOK_AGE;
    extrn TOK_IF, TOK_ELSE, TOK_WHILE, TOK_BREAK, TOK_CONTINUE, TOK_GOTO, TOK_SQT, TOK_STR;

    if(t == TOK_EOF) { return("EOF"); }
    if(t == TOK_ERROR) { return("ERROR"); }
    if(t == TOK_AUTO) { return("auto"); }
    if(t == TOK_EXTRN) { return("extrn"); }
    if(t == TOK_RETURN) { return("return"); }
    if(t == TOK_IDENT) { return("identifier"); }
    if(t == TOK_NUM) { return("number"); }
    if(t == TOK_EQ) { return("=="); }
    if(t == TOK_NEQ) { return("!="); }
    if(t == TOK_LE) { return("<="); }
    if(t == TOK_GE) { return(">="); }
    if(t == TOK_SHL) { return("<<"); }
    if(t == TOK_SHR) { return(">>"); }
    if(t == TOK_INC) { return("++"); }
    if(t == TOK_DEC) { return("--"); }
    if(t == TOK_APLUS) { return("=+"); }
    if(t == TOK_AMINUS) { return("=-"); }
    if(t == TOK_ASTAR) { return("=**"); }
    if(t == TOK_ASLASH) { return("=/"); }
    if(t == TOK_APERCENT) { return("=%"); }
    if(t == TOK_AAND) { return("=&"); }
    if(t == TOK_AOR) { return("=|"); }
    if(t == TOK_AXOR) { return("=^"); }
    if(t == TOK_ASHL) { return("=<<"); }
    if(t == TOK_ASHR) { return("=>>"); }
    if(t == TOK_AEQ) { return("==="); }
    if(t == TOK_ANEQ) { return("=!="); }
    if(t == TOK_ALT) { return("=<"); }
    if(t == TOK_ALE) { return("=<="); }
    if(t == TOK_AGT) { return("=>"); }
    if(t == TOK_AGE) { return("=>="); }
    if(t == TOK_IF) { return("if"); }
    if(t == TOK_ELSE) { return("else"); }
    if(t == TOK_WHILE) { return("while"); }
    if(t == TOK_BREAK) { return("break"); }
    if(t == TOK_CONTINUE) { return("continue"); }
    if(t == TOK_GOTO) { return("goto"); }
    if(t == TOK_SWITCH) { return("switch"); }
    if(t == TOK_DEFAULT) { return("default"); }
    if(t == TOK_CASE) { return("case"); }
    if(t == TOK_SQT) { return("character constant"); }
    if(t == TOK_STR) { return("string"); }

    b_lchar(tok_name_buf, 0, t); /* PUNCTUATORS ARE THEIR OWN ASCII CODE */
    b_lchar(tok_name_buf, 1, 0); /* '*0' */
    return(tok_name_buf);
}

expect_token(e) {
    extrn tok, printf, exit, tok_name, next_token;
    if(tok != e) {
        printf("Expected token %s ", tok_name(e));
        printf("got token %s*n", tok_name(tok));
        exit(1);
    }
    next_token();
}

/* LEFT IN %rax, RIGHT IN %rcx, RESULT IN %rax */
emit_binoper(oper) {
    extrn out, fprintf, printf, exit, tok_name;
    extrn TOK_PLUS, TOK_MINUS, TOK_STAR, TOK_SLASH, TOK_PERCENT;
    extrn TOK_EQ, TOK_NEQ, TOK_LT, TOK_GT, TOK_LE, TOK_GE, TOK_SHL, TOK_SHR;
    extrn TOK_AND, TOK_OR, TOK_CARET;

    if(oper == TOK_PLUS) {
        fprintf(out, "*taddq %%rcx, %%rax*n");
    }
    else if(oper == TOK_MINUS) {
        fprintf(out, "*tsubq %%rcx, %%rax*n");
    }
    else if(oper == TOK_STAR) {
        fprintf(out, "*timulq %%rcx, %%rax*n");
    }
    else if(oper == TOK_SLASH) {
        fprintf(out, "*tcqto*n*tidivq %%rcx*n");
    }
    else if(oper == TOK_PERCENT) {
        fprintf(out, "*tcqto*n*tidivq %%rcx*n*tmovq %%rdx, %%rax*n");
    }
    /* SIGNED COMPARISONS -> 0 OR 1 IN %rax */
    else if(oper == TOK_EQ) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsete %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_NEQ) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsetne %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_LT) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsetl %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_GT) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsetg %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_LE) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsetle %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_GE) {
        fprintf(out, "*tcmpq %%rcx, %%rax*n*tsetge %%al*n*tmovzbq %%al, %%rax*n");
    }
    else if(oper == TOK_AND) {
        fprintf(out, "*tandq %%rcx, %%rax*n");
    }
    else if(oper == TOK_OR) {
        fprintf(out, "*torq %%rcx, %%rax*n");
    }
    else if(oper == TOK_SHL) {
        fprintf(out, "*tshlq %%cl, %%rax*n");
    }
    else if(oper == TOK_SHR) {
        fprintf(out, "*tsarq %%cl, %%rax*n");
    }
    else if(oper == TOK_CARET) { 
        fprintf(out, "*txorq %%rcx, %%rax*n"); 
    }
    else {
        printf("Unknown operator %s*n", tok_name(oper)); exit(1);
    }
}

/* IF name == 0: INDIRECT CALL VIA FUNCTION POINTER IN %rax */
emit_call(name) {
    extrn tok, out, expect_token, bitwise, emit_push, emit_pop, stack_depth, printf, fprintf, exit;
    extrn TOK_LPAREN, TOK_RPAREN, TOK_COMMA;
    auto argc, i, pad, more, stack_args, frame_bytes;
    auto args_registers[4]; 
    args_registers[0] = "%rcx";
    args_registers[1] = "%rdx";
    args_registers[2] = "%r8";
    args_registers[3] = "%r9";
    argc = 0;

    if(name == 0) { emit_push("%rax"); }

    expect_token(TOK_LPAREN);
    if(tok != TOK_RPAREN) {
        more = 1;
        while(more) {
            bitwise();
            emit_push("%rax");
            argc = argc + 1;
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { more = 0; }
        }
    }
    expect_token(TOK_RPAREN);

    if(argc <= 4) { 
        i = argc - 1;
        while(i >= 0) {
            emit_pop(args_registers[i]);
            i = i - 1;
        }
        if (name == 0) { emit_pop("%rax"); }
        /* 32B WINDOWS X64 SHADOW SPACE + 8B PAD IF %rsp IS MISALIGNED */
        if (stack_depth % 2 != 0) { pad = 40; } 
        else { pad = 32; }

        fprintf(out, "*tsubq $%d, %%rsp*n", pad);
        if (name == 0) { fprintf(out, "*tcall **%%rax*n"); }
        else { fprintf(out, "*tcall %s*n", asm_sym(name)); }
        fprintf(out, "*taddq $%d, %%rsp*n", pad);
    }
    else {
        stack_args = argc - 4;
        /* SHADOW SPACE (32B) + STACK ARGS + 8B PAD ABOVE STACK ARGS IF MISALIGNED */
        pad = 0;
        if ((stack_depth + stack_args) % 2 != 0) { pad = 8; }
        frame_bytes = 32 + stack_args * 8 + pad;

        fprintf(out, "*tsubq $%lld, %%rsp*n", frame_bytes);

        /* COPY ARGS 5..N INTO 32(%rsp), 40(%rsp), ... */
        i = 4;
        while(i < argc) {
            fprintf(out, "*tmovq %lld(%%rsp), %%rax*n", frame_bytes + (argc - 1 - i) * 8);
            fprintf(out, "*tmovq %%rax, %lld(%%rsp)*n", 32 + (i - 4) * 8);
            i = i + 1;
        }
        /* LOAD ARGS 1..4 INTO %rcx, %rdx, %r8, %r9 */
        i = 0;
        while(i < 4) { fprintf(out, "*tmovq %lld(%%rsp), %s*n", frame_bytes + (argc - 1 - i) * 8, args_registers[i]); i = i + 1; }
        
        if (name == 0) {
            fprintf(out, "*tmovq %lld(%%rsp), %%rax*n", frame_bytes + argc * 8);
            fprintf(out, "*tcall **%%rax*n");
            fprintf(out, "*taddq $%lld, %%rsp*n", frame_bytes + (argc + 1) * 8);
            stack_depth = stack_depth - (argc + 1);
        }
        else {
            fprintf(out, "*tcall %s*n", asm_sym(name));
            fprintf(out, "*taddq $%lld, %%rsp*n", frame_bytes + argc * 8);
            stack_depth = stack_depth - argc;
        }
    }
}

parse_factor() {
    extrn TOK_NUM, TOK_LPAREN, TOK_RPAREN, TOK_MINUS, TOK_NOT, TOK_IDENT, 
    TOK_STAR, TOK_SQT, TOK_STR, TOK_AND, TOK_LBRACK, TOK_RBRACK, TOK_INC, TOK_DEC, TOK_TILDE;
    extrn tok, tok_val, tok_str, out, var_is_extrn, var_names, var_offset, str_len, str_buf, MAX_IDENT;
    extrn emit_rvalue, parse_assign, lbl_ids, find_or_add_label, strncpy, b_char, b_lchar, printf, fprintf, exit;
    auto i, str_lbl, is_lval, oper;
    if(tok == TOK_NUM) {
        fprintf(out, "*tmovabsq $%llu, %%rax*n", tok_val); expect_token(TOK_NUM); is_lval = 0;
    }
    else if(tok == TOK_LPAREN) {
        expect_token(TOK_LPAREN);
        is_lval = parse_assign();
        expect_token(TOK_RPAREN);
    }
    else if(tok == TOK_MINUS) {
        expect_token(TOK_MINUS);
        emit_rvalue(parse_factor());
        fprintf(out, "*tnegq %%rax*n");
        return(0);
    }
    else if(tok == TOK_NOT) {
        expect_token(TOK_NOT);
        emit_rvalue(parse_factor());
        fprintf(out, "*tcmpq $0, %%rax*n*tsete %%al*n*tmovzbq %%al, %%rax*n");
        return(0);
    }
    else if(tok == TOK_TILDE) {
        expect_token(TOK_TILDE);
        emit_rvalue(parse_factor());
        fprintf(out, "*tnotq %%rax*n");
        return(0);
    }
    else if(tok == TOK_IDENT) {
        auto name[8];
        strncpy(name, tok_str, MAX_IDENT - 1);
        b_lchar(name, MAX_IDENT - 1, 0);
        expect_token(TOK_IDENT);
        if(tok == TOK_LPAREN) {
            auto lidx;
            lidx = find_local_idx(name);
            if(lidx >= 0) { fprintf(out, "*tmovq %d(%%rbp), %%rax*n", var_offset[lidx]); emit_call(0); }
            else { emit_call(name); }
            is_lval = 0;
        }
        else {
            auto idx, lbl_idx;
            idx = find_var_idx(name);
            if(idx >= 0) {
                if(var_is_extrn[idx]) fprintf(out, "*tleaq %s(%%rip), %%rax*n", asm_sym(var_names + idx * MAX_IDENT));
                else { fprintf(out, "*tleaq %d(%%rbp), %%rax*n", var_offset[idx]); }
                is_lval = 1;
            }
            else {
                /* IMPLICIT INTERNAL LABEL REFERENCE (kbman.html 6.3) */
                lbl_idx = find_or_add_label(name);
                fprintf(out, "*tleaq .L%lld(%%rip), %%rax*n", lbl_ids[lbl_idx]);
                is_lval = 0;
            }
        }
    }
    else if(tok == TOK_SQT) {
        fprintf(out, "*tmovabsq $%llu, %%rax*n", tok_val);
        expect_token(TOK_SQT); is_lval = 0;
    }
    else if(tok == TOK_STR) {
        /* EMIT NULL-TERMINATED BYTES IN .rodata AND LOAD ADDRESS */
        i = 0;
        str_lbl = new_label();
        fprintf(out, "*t.section .rodata*n.L%d:*n*t.byte ", str_lbl);
        while(i < str_len) {
            fprintf(out, "%d, ", b_char(str_buf, i));
            i = i + 1;
        }
        fprintf(out, "0*n*t.text*n");
        fprintf(out, "*tleaq .L%d(%%rip), %%rax*n", str_lbl);
        expect_token(TOK_STR); is_lval = 0;
    }
    else if(tok == TOK_STAR) {
        expect_token(TOK_STAR);
        emit_rvalue(parse_factor());
        return(1);
    }
    else if(tok == TOK_AND) {
        expect_token(TOK_AND);
        if (parse_factor() == 0) { printf("Cannot take address of non-lvalue*n"); exit(1); }
        return(0);
    }
    else if(tok == TOK_INC | tok == TOK_DEC) {
        oper = tok;
        expect_token(oper);
        if(parse_factor() == 0) { printf("Invalid increment/decrement target*n"); exit(1); }
        if(oper == TOK_INC) { fprintf(out, "*taddq $1, (%%rax)*n"); }
        else { fprintf(out, "*tsubq $1, (%%rax)*n"); }
        fprintf(out, "*tmovq (%%rax), %%rax*n");
        return(0);
    }
    else {
        printf("Expected expression, got token %s*n", tok_name(tok)); exit(1);
    }
    /* POSTFIX: BASE[IDX] (LVALUE), CALLEE(ARGS) (RVALUE), LV++ / LV-- (RVALUE) */
    while (tok == TOK_LBRACK | tok == TOK_LPAREN | tok == TOK_INC | tok == TOK_DEC) {
        if (tok == TOK_LBRACK) {
            emit_rvalue(is_lval);
            expect_token(TOK_LBRACK);
            emit_push("%rax");
            bitwise();
            expect_token(TOK_RBRACK);
            emit_pop("%rcx");
            fprintf(out, "*tleaq (%%rcx, %%rax, 8), %%rax*n");
            is_lval = 1;
        }
        else if (tok == TOK_LPAREN) { emit_rvalue(is_lval); emit_call(0); is_lval = 0; }
        else {
            if (is_lval == 0) { printf("Invalid increment/decrement target*n"); exit(1); }
            oper = tok;
            expect_token(oper);
            fprintf(out, "*tmovq %%rax, %%rcx*n");
            fprintf(out, "*tmovq (%%rcx), %%rax*n");
            if (oper == TOK_INC) { fprintf(out, "*taddq $1, (%%rcx)*n"); }
            else { fprintf(out, "*tsubq $1, (%%rcx)*n"); }
            is_lval = 0;
        }
    }
    return(is_lval);
}

parse_term() {
    extrn tok, TOK_STAR, TOK_SLASH, TOK_PERCENT;
    extrn out, fprintf, parse_factor, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto oper, is_lval;

    is_lval = parse_factor();
    while (tok == TOK_STAR | tok == TOK_SLASH | tok == TOK_PERCENT) {
        emit_rvalue(is_lval);
        is_lval = 0;
        oper = tok;
        expect_token(oper);
        emit_push("%rax");
        emit_rvalue(parse_factor());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
    return(is_lval);
}

parse_expression() {
    extrn tok, TOK_PLUS, TOK_MINUS;
    extrn out, fprintf, parse_term, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto oper, is_lval;

    is_lval = parse_term();
    while (tok == TOK_PLUS | tok == TOK_MINUS) {
        emit_rvalue(is_lval);
        is_lval = 0;
        oper = tok;
        expect_token(oper);
        emit_push("%rax");
        emit_rvalue(parse_term());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
    return(is_lval);
}

parse_shift() {
    extrn tok, TOK_SHL, TOK_SHR;
    extrn out, fprintf, parse_expression, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto oper, is_lval;

    is_lval = parse_expression();
    while(tok == TOK_SHL | tok == TOK_SHR) {
        emit_rvalue(is_lval);
        is_lval = 0;
        oper = tok;
        expect_token(oper);
        emit_push("%rax");
        emit_rvalue(parse_expression());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
    return(is_lval);
}

/* EVALUATES EXPRESSION AND LEAVES RESULT IN %rax */
parse_comparison() {
    extrn tok, TOK_LT, TOK_GT, TOK_LE, TOK_GE;
    extrn out, fprintf, parse_shift, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto oper, is_lval;

    is_lval = parse_shift();
    while (tok == TOK_LT | tok == TOK_GT | tok == TOK_LE | tok == TOK_GE) {
        emit_rvalue(is_lval);
        is_lval = 0;
        oper = tok;
        expect_token(oper);
        emit_push("%rax");
        emit_rvalue(parse_shift());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
    return(is_lval);
}

parse_equality() {
    extrn tok, TOK_EQ, TOK_NEQ;
    extrn out, fprintf, parse_comparison, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto oper, is_lval;

    is_lval = parse_comparison();
    while (tok == TOK_EQ | tok == TOK_NEQ) {
        emit_rvalue(is_lval);
        is_lval = 0;
        oper = tok;
        expect_token(oper);
        emit_push("%rax");
        emit_rvalue(parse_comparison());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
    return(is_lval);
}

parse_bitwise_and() {
    extrn tok, TOK_AND;
    extrn out, fprintf, parse_equality, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto is_lval;

    is_lval = parse_equality();
    while (tok == TOK_AND) {
        emit_rvalue(is_lval);
        is_lval = 0;
        expect_token(TOK_AND);
        emit_push("%rax");
        emit_rvalue(parse_equality());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(TOK_AND);
    }
    return(is_lval);
}

parse_bitwise_xor() {
    extrn tok, TOK_CARET;
    extrn out, fprintf, parse_bitwise_and, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto is_lval;

    is_lval = parse_bitwise_and();
    while (tok == TOK_CARET) {
        emit_rvalue(is_lval);
        is_lval = 0;
        expect_token(TOK_CARET);
        emit_push("%rax");
        emit_rvalue(parse_bitwise_and());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(TOK_CARET);
    }
    return(is_lval);
}

parse_bitwise_or() {
    extrn tok, TOK_OR;
    extrn out, fprintf, parse_bitwise_xor, expect_token, emit_push, emit_pop, emit_binoper, emit_rvalue;
    auto is_lval;

    is_lval = parse_bitwise_xor();
    while (tok == TOK_OR) {
        emit_rvalue(is_lval);
        is_lval = 0;
        expect_token(TOK_OR);
        emit_push("%rax");
        emit_rvalue(parse_bitwise_xor());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        emit_pop("%rax");
        emit_binoper(TOK_OR);
    }
    return(is_lval);
}

parse_ternary() {
    extrn tok, TOK_QMARK, TOK_COLON, out;
    extrn parse_bitwise_or, bitwise, emit_rvalue, expect_token, new_label, fprintf;
    auto false_lbl, end_lbl, is_lval;

    is_lval = parse_bitwise_or();
    if(tok == TOK_QMARK) {
        emit_rvalue(is_lval);
        false_lbl = new_label();
        end_lbl = new_label();
        expect_token(TOK_QMARK);
        fprintf(out, "*tcmpq $0, %%rax*n*tje .L%lld*n", false_lbl);
        bitwise();
        expect_token(TOK_COLON);
        fprintf(out, "*tjmp .L%lld*n", end_lbl);
        fprintf(out, ".L%lld:*n", false_lbl);
        emit_rvalue(parse_ternary());
        fprintf(out, ".L%lld:*n", end_lbl);
        return(0);
    }
    return(is_lval);
}

/* MAPS COMPOUND ASSIGNMENT TOKEN (=+, =-, ...) TO ITS BINARY OPERATOR TOKEN, OR 0 */
compound_to_binop(t) {
    extrn TOK_APLUS, TOK_AMINUS, TOK_ASTAR, TOK_ASLASH, TOK_APERCENT;
    extrn TOK_AAND, TOK_AOR, TOK_ASHL, TOK_ASHR, TOK_AXOR;
    extrn TOK_AEQ, TOK_ANEQ, TOK_ALT, TOK_ALE, TOK_AGT, TOK_AGE;
    extrn TOK_PLUS, TOK_MINUS, TOK_STAR, TOK_SLASH, TOK_PERCENT;
    extrn TOK_AND, TOK_OR, TOK_SHL, TOK_SHR, TOK_CARET;
    extrn TOK_EQ, TOK_NEQ, TOK_LT, TOK_LE, TOK_GT, TOK_GE;

    if(t == TOK_APLUS) return(TOK_PLUS);
    if(t == TOK_AMINUS) return(TOK_MINUS);
    if(t == TOK_ASTAR) return(TOK_STAR);
    if(t == TOK_ASLASH) return(TOK_SLASH);
    if(t == TOK_APERCENT) return(TOK_PERCENT);
    if(t == TOK_AAND) return(TOK_AND);
    if(t == TOK_AOR) return(TOK_OR);
    if(t == TOK_ASHL) return(TOK_SHL);
    if(t == TOK_ASHR) return(TOK_SHR);
    if(t == TOK_AEQ) return(TOK_EQ);
    if(t == TOK_ANEQ) return(TOK_NEQ);
    if(t == TOK_ALT) return(TOK_LT);
    if(t == TOK_ALE) return(TOK_LE);
    if(t == TOK_AGT) return(TOK_GT);
    if(t == TOK_AGE) return(TOK_GE);
    if(t == TOK_AXOR) return(TOK_CARET);
    return(0);
}

parse_assign() {
    extrn tok, TOK_EQUALS, out;
    extrn parse_ternary, compound_to_binop, emit_binoper, emit_rvalue;
    extrn emit_push, emit_pop, expect_token, fprintf, printf, exit;
    auto is_lval, binop;

    is_lval = parse_ternary();
    if(tok == TOK_EQUALS) {
        if (is_lval == 0) { printf("Invalid assignment target*n"); exit(1); }
        expect_token(TOK_EQUALS);
        emit_push("%rax");
        emit_rvalue(parse_assign());
        emit_pop("%rcx");
        fprintf(out, "*tmovq %%rax, (%%rcx)*n");
        return(0);
    }

    binop = compound_to_binop(tok);
    if(binop != 0) { /* PEEK SAVED LVALUE ADDR ON STACK SO IT SURVIVES emit_binoper */
        if (is_lval == 0) { printf("Invalid assignment target*n"); exit(1); }
        expect_token(tok);
        emit_push("%rax");
        emit_rvalue(parse_assign());
        fprintf(out, "*tmovq %%rax, %%rcx*n");
        fprintf(out, "*tmovq (%%rsp), %%rax*n");
        fprintf(out, "*tmovq (%%rax), %%rax*n");
        emit_binoper(binop);
        emit_pop("%rcx");
        fprintf(out, "*tmovq %%rax, (%%rcx)*n");
        return(0);
    }
    return(is_lval);
}

/* TOP-LEVEL EXPRESSION ENTRY POINT */
bitwise() { extrn parse_assign, emit_rvalue; emit_rvalue(parse_assign()); }

/* PARSES AN INTEGER OR CHARACTER CONSTANT (WITH OPTIONAL UNARY '-') */
parse_const() {
    extrn tok, tok_val, TOK_MINUS, TOK_NUM, TOK_SQT;
    extrn expect_token, printf, exit, tok_name;
    auto neg, val;

    neg = 0;
    if(tok == TOK_MINUS) { neg = 1; expect_token(TOK_MINUS); }
    if(tok == TOK_NUM) {  val = tok_val; expect_token(TOK_NUM); }
    else if(tok == TOK_SQT) { val = tok_val; expect_token(TOK_SQT); }
    else{ printf("Expected constant, got token %s*n", tok_name(tok)); exit(1); }
    if(neg) { val = -val; }
    return(val);
}

/* PARSES ONE extrn OR auto DECLARATION PREFIX */
parse_decl() {
    extrn tok, tok_val, out, var_count, auto_count, var_offset, MAX_VARS;
    extrn TOK_EXTRN, TOK_AUTO, TOK_IDENT, TOK_COMMA, TOK_SEMICOLON, TOK_LBRACK, TOK_RBRACK, TOK_NUM;
    extrn add_var, expect_token, fprintf, printf, exit;
    auto var_idx, count, data_offset, more;

    if(tok == TOK_EXTRN) {
        expect_token(TOK_EXTRN);
        if(tok == TOK_IDENT) { add_var(1); } /* true */
        expect_token(TOK_IDENT);
        while(tok == TOK_COMMA) {
            expect_token(TOK_COMMA);
            if(tok == TOK_IDENT) { add_var(1); } /* true */
            expect_token(TOK_IDENT);
        }
        expect_token(TOK_SEMICOLON);
    }
    else if(tok == TOK_AUTO) {
        expect_token(TOK_AUTO);
        more = 1;
        while(more) {
            if (tok == TOK_IDENT) { add_var(0); } /* false */
            expect_token(TOK_IDENT);
            var_idx = var_count - 1;
            count = 0;
            if(tok == TOK_LBRACK) {
                /* AUTO V[N]: ALLOCATES N WORDS (0..N-1) */
                expect_token(TOK_LBRACK);
                if(tok != TOK_NUM | tok_val == 0 | tok_val > MAX_VARS) { printf("Invalid array size*n"); exit(1); }
                count = tok_val;
                expect_token(TOK_NUM);
                expect_token(TOK_RBRACK);
            }
            else if(tok == TOK_NUM) {
                /* CLASSIC B AUTO V N: ALLOCATES N + 1 WORDS (0..N) */
                if(tok_val >= MAX_VARS) { printf("Invalid array size*n"); exit(1); }
                count = tok_val + 1;
                expect_token(TOK_NUM);
            }
            if(count > 0) {
                if(auto_count + count > MAX_VARS) { printf("Too many local variables/array elements*n"); exit(1); }
                auto_count = auto_count + count;
                data_offset = -auto_count * 8;
                fprintf(out, "*tleaq %lld(%%rbp), %%rax*n", data_offset);
                fprintf(out, "*tmovq %%rax, %lld(%%rbp)*n", var_offset[var_idx]);
            }
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { more = 0; }
        }
        expect_token(TOK_SEMICOLON);
    }
}

parse_statement() {
    extrn tok, tok_str, tok_val, out, return_lbl;
    extrn var_count, auto_count, var_offset, var_is_extrn, var_names;
    extrn MAX_IDENT, MAX_VARS;
    extrn TOK_LBRACE, TOK_RBRACE, TOK_EOF, TOK_RETURN, TOK_SEMICOLON;
    extrn TOK_LPAREN, TOK_RPAREN, TOK_EXTRN, TOK_IDENT, TOK_COMMA;
    extrn TOK_AUTO, TOK_LBRACK, TOK_RBRACK, TOK_NUM, TOK_EQUALS;
    extrn TOK_IF, TOK_ELSE, TOK_WHILE;
    extrn expect_token, fprintf, printf, exit, bitwise, add_var;
    extrn parse_factor, parse_decl, emit_push, emit_pop, emit_call, find_var_idx;
    extrn strncpy, b_lchar, new_label, tok_name;
    extrn TOK_BREAK, TOK_CONTINUE, break_stack, break_depth, cont_stack, cont_depth, MAX_LOOP;
    extrn TOK_GOTO, TOK_COLON, lbl_ids, lbl_defined, find_or_add_label, peek_is_colon;
    extrn TOK_SWITCH, TOK_CASE, TOK_DEFAULT, MAX_SWITCH;
    extrn sw_depth, sw_case_start, sw_default_lbl, case_count, case_vals, case_lbls;
    extrn parse_const, add_case;
    auto var_idx, count, data_offset, else_lbl, end_lbl, start_lbl, more, lidx, disp_lbl, cval, clbl, i, had_decl;

    /* CONSUME LEADING extrn/auto PREFIX DECLARATIONS (kbman.html 6.1-6.2) */
    had_decl = 0;
    while (tok == TOK_EXTRN | tok == TOK_AUTO) { parse_decl(); had_decl = 1; }
    if (had_decl) { if (tok == TOK_RBRACE | tok == TOK_EOF) { return(0); } }
    if (tok == TOK_LBRACE) {
        expect_token(TOK_LBRACE);
        while (tok != TOK_RBRACE & tok != TOK_EOF) {
            parse_statement();
        }
        expect_token(TOK_RBRACE);
    }
    else if (tok == TOK_RETURN) {
        expect_token(TOK_RETURN);
        if (tok == TOK_SEMICOLON) {
            expect_token(TOK_SEMICOLON);
            fprintf(out, "*tjmp .L%lld*n", return_lbl);
            return(0);
        }
        expect_token(TOK_LPAREN);
        bitwise();
        expect_token(TOK_RPAREN);
        expect_token(TOK_SEMICOLON);
        fprintf(out, "*tjmp .L%lld*n", return_lbl);
    }
    else if (tok == TOK_IF) {
        else_lbl = new_label();
        expect_token(TOK_IF);
        expect_token(TOK_LPAREN);
        bitwise();
        expect_token(TOK_RPAREN);
        fprintf(out, "*tcmpq $0, %%rax*n*tje .L%lld*n", else_lbl);
        parse_statement();

        if (tok == TOK_ELSE) {
            end_lbl = new_label();
            expect_token(TOK_ELSE);
            fprintf(out, "*tjmp .L%lld*n", end_lbl);
            fprintf(out, ".L%lld:*n", else_lbl);
            parse_statement();
            fprintf(out, ".L%lld:*n", end_lbl);
        }
        else {
            fprintf(out, ".L%lld:*n", else_lbl);
        }
    }
    else if(tok == TOK_WHILE) {
        start_lbl = new_label();
        end_lbl = new_label();
        expect_token(TOK_WHILE);
        expect_token(TOK_LPAREN);
        fprintf(out, ".L%lld:*n", start_lbl);
        bitwise();
        expect_token(TOK_RPAREN);
        fprintf(out, "*tcmpq $0, %%rax*n*tje .L%lld*n", end_lbl);
        if (break_depth >= MAX_LOOP | cont_depth >= MAX_LOOP) {
            printf("Loop nesting too deep*n"); exit(1);
        }
        break_stack[break_depth] = end_lbl;
        break_depth = break_depth + 1;
        cont_stack[cont_depth] = start_lbl;
        cont_depth = cont_depth + 1;
        parse_statement();
        break_depth = break_depth - 1;
        cont_depth = cont_depth - 1;
        fprintf(out, "*tjmp .L%lld*n", start_lbl);
        fprintf(out, ".L%lld:*n", end_lbl);
    }
    else if(tok == TOK_BREAK) {
        expect_token(TOK_BREAK);
        expect_token(TOK_SEMICOLON);
        if(break_depth == 0) { printf("break outside loop or switch*n"); exit(1); }
        fprintf(out, "*tjmp .L%lld*n", break_stack[break_depth - 1]);
    }
    else if(tok == TOK_CONTINUE) {
        expect_token(TOK_CONTINUE);
        expect_token(TOK_SEMICOLON);
        if(cont_depth == 0) { printf("continue outside loop*n"); exit(1); }
        fprintf(out, "*tjmp .L%lld*n", cont_stack[cont_depth - 1]);
    }
    else if(tok == TOK_GOTO) {
        expect_token(TOK_GOTO);
        if(tok == TOK_IDENT) {
            if(peek_char() == 59) { /* ';' */
                if(find_var_idx(tok_str) < 0) {
                    /* FAST PATH: DIRECT JUMP TO LABEL */
                    lidx = find_or_add_label(tok_str);
                    expect_token(TOK_IDENT);
                    expect_token(TOK_SEMICOLON);
                    fprintf(out, "*tjmp .L%lld*n", lbl_ids[lidx]);
                    return(0);
                }
            }
        }
        /* COMPUTED GOTO: JUMP TO CODE ADDRESS EVALUATED IN %rax */
        bitwise();
        expect_token(TOK_SEMICOLON);
        fprintf(out, "*tjmp **%%rax*n");
    }
    else if(tok == TOK_SWITCH) {
        disp_lbl = new_label();
        end_lbl = new_label();
        expect_token(TOK_SWITCH);
        bitwise();
        fprintf(out, "*tjmp .L%lld*n", disp_lbl);

        if(sw_depth >= MAX_SWITCH | break_depth >= MAX_LOOP) {
            printf("Switch nesting too deep*n"); exit(1);
        }
        sw_case_start[sw_depth] = case_count;
        sw_default_lbl[sw_depth] = -1;
        sw_depth = sw_depth + 1;
        break_stack[break_depth] = end_lbl;
        break_depth = break_depth + 1;
        parse_statement();

        fprintf(out, "*tjmp .L%lld*n", end_lbl);
        fprintf(out, ".L%lld:*n", disp_lbl);
        i = sw_case_start[sw_depth - 1];
        while(i < case_count) {
            /* USE movabsq SO FULL 64-BIT / NEGATIVE / MULTI-CHAR CONSTANTS WORK */
            fprintf(out, "*tmovabsq $%lld, %%rcx*n", case_vals[i]);
            fprintf(out, "*tcmpq %%rcx, %%rax*n*tje .L%lld*n", case_lbls[i]);
            i = i + 1;
        }
        if(sw_default_lbl[sw_depth - 1] >= 0) { fprintf(out, "*tjmp .L%lld*n", sw_default_lbl[sw_depth - 1]); }
        fprintf(out, ".L%lld:*n", end_lbl);
        case_count = sw_case_start[sw_depth - 1];
        sw_depth = sw_depth - 1;
        break_depth = break_depth - 1;
    }
    else if(tok == TOK_CASE) {
        expect_token(TOK_CASE);
        cval = parse_const();
        expect_token(TOK_COLON);
        clbl = add_case(cval);
        fprintf(out, ".L%lld:*n", clbl);
        parse_statement();
    }
    else if(tok == TOK_DEFAULT) {
        expect_token(TOK_DEFAULT);
        expect_token(TOK_COLON);
        if(sw_depth == 0) { printf("default outside switch*n"); exit(1); }
        if(sw_default_lbl[sw_depth - 1] >= 0) { printf("Duplicate default label*n"); exit(1); }
        clbl = new_label();
        sw_default_lbl[sw_depth - 1] = clbl;
        fprintf(out, ".L%lld:*n", clbl);
        parse_statement();
    }
    else if(tok == TOK_SEMICOLON) { expect_token(TOK_SEMICOLON); }
        else if(tok == TOK_IDENT) {
        if(peek_char() == 58) { /* ':' */
            if(find_var_idx(tok_str) >= 0) { printf("Label '%s' conflicts with variable*n", tok_str); exit(1); }
            lidx = find_or_add_label(tok_str);
            if(lbl_defined[lidx]) { printf("Duplicate label '%s'*n", tok_str); exit(1); }
            lbl_defined[lidx] = 1;
            expect_token(TOK_IDENT);
            expect_token(TOK_COLON);
            fprintf(out, ".L%lld:*n", lbl_ids[lidx]);
            parse_statement();
        }
        else { bitwise(); expect_token(TOK_SEMICOLON); }
    }
    else { bitwise(); expect_token(TOK_SEMICOLON); }
}

/* WIN64 ABI: SPILL REG ARGS INTO SHADOW SPACE (+16..+40(%rbp)) FOR CONTIGUOUS VARARGS */
parse_params() {
    extrn tok, TOK_RPAREN, TOK_IDENT, TOK_COMMA;
    extrn var_offset, var_count, auto_count, out;
    extrn add_var, expect_token, fprintf;
    auto prm_count, more;

    prm_count = 0;
    if(tok != TOK_RPAREN) {
        /* SPILL ALL 4 REG ARGS EVEN IF FEWER FORMALS ARE NAMED (E.G. printf(fmt, x1)) */
        fprintf(out, "*tmovq %%rcx, 16(%%rbp)*n");
        fprintf(out, "*tmovq %%rdx, 24(%%rbp)*n");
        fprintf(out, "*tmovq %%r8, 32(%%rbp)*n");
        fprintf(out, "*tmovq %%r9, 40(%%rbp)*n");

        more = 1;
        while(more) {
            if(tok == TOK_IDENT) {
                add_var(0); /* false */
                auto_count = auto_count - 1; /* LIVES IN CALLER HOME/ARG AREA, NOT LOCAL FRAME */
                var_offset[var_count - 1] = 16 + prm_count * 8;
            }
            expect_token(TOK_IDENT);
            prm_count = prm_count + 1;
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { more = 0; }
        }
    }
}

parse_function() {
    extrn return_lbl, TOK_LPAREN, TOK_RPAREN;
    extrn out, new_label, expect_token, parse_params, parse_statement, fprintf, check_labels, clear_stack, auto_count;
    auto frame_bytes;

    return_lbl = new_label();
    fprintf(out, "*tpushq %%rbp*n*tmovq %%rsp, %%rbp*n*tsubq $.Lf%lld, %%rsp*n", return_lbl);
    expect_token(TOK_LPAREN);
    parse_params();
    expect_token(TOK_RPAREN);
    parse_statement();
    frame_bytes = ((auto_count + 1) / 2) * 16;
    fprintf(out, ".L%lld:*n*tmovq %%rbp, %%rsp*n*tpopq %%rbp*n*tret*n", return_lbl);
    fprintf(out, "*t.set .Lf%lld, %lld*n", return_lbl, frame_bytes);
    check_labels();
    clear_stack();
}

/* EMITS ONE .quad INITIALIZER WORD INTO CURRENT .data SECTION */
parse_ival() {
    extrn tok, tok_str, str_buf, str_len, out;
    extrn TOK_NUM, TOK_MINUS, TOK_SQT, TOK_STR, TOK_IDENT;
    extrn parse_const, expect_token, new_label, asm_sym, b_char, fprintf, printf, exit, tok_name;
    auto val, i, str_lbl;

    if(tok == TOK_NUM | tok == TOK_MINUS | tok == TOK_SQT) {
        val = parse_const(); fprintf(out, "*t.quad %lld*n", val);
    }
    else if(tok == TOK_STR) {
        /* EMIT BYTES IN .rodata, THEN RETURN TO .data FOR THE POINTER WORD */
        i = 0;
        str_lbl = new_label();
        fprintf(out, "*t.section .rodata*n.L%lld:*n*t.byte ", str_lbl);
        while(i < str_len) {
            fprintf(out, "%d, ", b_char(str_buf, i));
            i = i + 1;
        }
        fprintf(out, "0*n*t.data*n");
        fprintf(out, "*t.quad .L%lld*n", str_lbl);
        expect_token(TOK_STR);
    }
    else if(tok == TOK_IDENT) {
        fprintf(out, "*t.quad %s*n", asm_sym(tok_str)); expect_token(TOK_IDENT);
    }
    else {
        printf("Expected initializer, got token %s*n", tok_name(tok)); exit(1);
    }
}

parse_toplevel() {
    extrn tok, tok_str, tok_val, TOK_IDENT, TOK_LPAREN, TOK_NUM, TOK_SEMICOLON, TOK_LBRACK, TOK_RBRACK;
    extrn out, strcpy, expect_token, parse_function, new_label, fprintf, printf, tok_name, exit;
    extrn TOK_MINUS, TOK_SQT, TOK_STR, TOK_COMMA, parse_ival, asm_sym;
    auto name[8], count, init_count, data_lbl, s; /* 8 WORDS = 64 BYTES (MAX_IDENT) */

    strcpy(name, tok_str);
    expect_token(TOK_IDENT);
    s = asm_sym(name);

    if (tok == TOK_LPAREN) {
        /* FUNCTION */
        fprintf(out, "*t.text*n*t.globl %s*n%s:*n", s, s);
        parse_function();
    }
    else if (tok == TOK_SEMICOLON) {
        /* IMPLICITLY ZERO-INITIALIZED GLOBAL SCALAR */
        fprintf(out, "*t.data*n*t.globl %s*n%s:*n*t.quad 0*n", s, s);
        expect_token(TOK_SEMICOLON);
    }
    else if (tok == TOK_NUM | tok == TOK_MINUS | tok == TOK_SQT | tok == TOK_STR | tok == TOK_IDENT) {
        /* GLOBAL SCALAR OR CONSECUTIVE INITIALIZER LIST */
        fprintf(out, "*t.data*n*t.globl %s*n%s:*n", s, s);
        parse_ival();
        while(tok == TOK_COMMA) { expect_token(TOK_COMMA); parse_ival(); }
        expect_token(TOK_SEMICOLON);
    }
        else if (tok == TOK_LBRACK) {
        /* B GLOBAL VECTOR: POINTER WORD + ELEMENT STORAGE
           - v[N] / auto v[N]: N WORDS (0..N-1)
           - v[]; : 1 ZEROED WORD (0..0, PER kbman.html 7.2)
           - auto v N; : N + 1 WORDS (0..N, CLASSIC B) */
        expect_token(TOK_LBRACK);
        count = 0;
        if(tok != TOK_RBRACK) {
            if(tok != TOK_NUM | tok_val == 0) { printf("Invalid global array size*n"); exit(1); }
            count = tok_val;
            expect_token(TOK_NUM);
        }
        expect_token(TOK_RBRACK);
        if(count == 0 & tok == TOK_SEMICOLON) { count = 1; }

        data_lbl = new_label();
        fprintf(out, "*t.data*n*t.globl %s*n%s:*n", s, s);
        fprintf(out, "*t.quad .L%lld*n.L%lld:*n", data_lbl, data_lbl);

        init_count = 0;
        if(tok != TOK_SEMICOLON) {  parse_ival(); init_count = 1;
            while(tok == TOK_COMMA) {
                expect_token(TOK_COMMA); parse_ival(); init_count = init_count + 1;
            }
        }
        expect_token(TOK_SEMICOLON);
        if (count > init_count) { fprintf(out, "*t.zero %llu*n", (count - init_count) * 8); }
    }
    else {
        printf("Expected (, [, ;, or number after %s, got token %s*n", name, tok_name(tok));
        exit(1);
    }
}

parse_program() {
    extrn tok, TOK_EOF, next_token, parse_toplevel;
    next_token();
    while(tok != TOK_EOF) { parse_toplevel(); }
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

has_ext(path, ext) {
    extrn strlen, strncmp;
    auto plen, elen;

    plen = strlen(path);
    elen = strlen(ext);
    if(plen < elen) { return(0); }
    return(strncmp(path + (plen - elen), ext, elen + 1) == 0);
}

is_input_file(path) {
    extrn has_ext;
    if(has_ext(path, ".b")) { return(1); }
    if(has_ext(path, ".o")) { return(1); }
    if(has_ext(path, ".s")) { return(1); }
    if(has_ext(path, ".S")) { return(1); }
    if(has_ext(path, ".a")) { return(1); }
    if(has_ext(path, ".c")) { return(1); }
    if(has_ext(path, ".obj")) { return(1); }
    return(0);
}

append_str(buf, max_len, s) {
    extrn strlen, strcpy, printf, exit;
    auto len, slen;
    len = strlen(buf);
    slen = strlen(s);
    if(len + slen >= max_len) { printf("Command line too long*n"); exit(1); }
    strcpy(buf + len, s);
}

append_quoted(buf, max_len, s) {
    extrn append_str;
    append_str(buf, max_len, " *"");
    append_str(buf, max_len, s);
    append_str(buf, max_len, "*"");
}

/* DERIVES DEFAULT OUTPUT NAME IN CWD: dir/foo.b + ".o" -> "foo.o" */
make_default_out(path, ext, dst, max_len) {
    extrn strlen, b_char, b_lchar, append_str, printf, exit;
    auto len, i, base, dot, c, stem_len;

    len = strlen(path);
    base = 0;
    i = 0;
    while(i < len) {
        c = b_char(path, i);
        if (c == 47 | c == 92) { base = i + 1; } /* '/' OR '\' */
        i = i + 1;
    }

    dot = len;
    i = base;
    while(i < len) {
        if (b_char(path, i) == 46) { dot = i; } /* '.' */
        i = i + 1;
    }

    stem_len = dot - base;
    if(stem_len <= 0 | stem_len >= max_len) { printf("Invalid filename '%s'*n", path); exit(1); }

    i = 0;
    while(i < stem_len) {
        b_lchar(dst, i, b_char(path, base + i));
        i = i + 1;
    }
    b_lchar(dst, stem_len, 0);
    append_str(dst, max_len, ext);
}

/* EMITS SHARED B RUNTIME HELPERS ONCE AT LINK TIME (WINDOWS X64 ABI: %rcx=s, %rdx=i, %r8=c) */
emit_runtime(rt_path) {
    extrn fopen, fprintf, fclose, printf, exit;
    auto f;
    f = fopen(rt_path, "w");
    if (!f) { printf("Cannot open %s*n", rt_path); exit(1); }

    fprintf(f, "*t.text*n*t.globl b_char*n*t.globl char*nb_char:*nchar:*n*tmovzbq (%%rcx, %%rdx, 1), %%rax*n*tret*n");
    fprintf(f, "*t.globl b_lchar*n*t.globl lchar*nb_lchar:*nlchar:*n*tmovb %%r8b, (%%rcx, %%rdx, 1)*n*tmovzbq %%r8b, %%rax*n*tret*n");
    fclose(f);
}

/* COMPILES ONE .b TRANSLATION UNIT INTO AN ISOLATED .s FILE */
compile_b_file(src_path, asm_path) {
    extrn seek, out, label_id;
    extrn read_file, fopen, fclose, parse_program, clear_stack, free, printf, exit;
    auto src;
    clear_stack();
    label_id = 0;
    src = read_file(src_path);
    seek = src;
    out = fopen(asm_path, "w");
    if(!out) { printf("Cannot open %s*n", asm_path); free(src); exit(1); }
    parse_program();
    fclose(out);
    free(src);
}

/* -------------------------------------------------- */
/* MAIN */
main(argc, argv) {
    extrn MAX_INPUTS, MAX_CMD, in_files, cmd_buf, out_name_buf, tmp_name_buf;
    extrn strncmp, strcpy, sprintf, system, remove, printf, b_char;
    extrn has_ext, is_input_file, append_str, append_quoted, make_default_out;
    extrn emit_runtime, compile_b_file;
    auto i, arg, in_count, opt_c, opt_S, out_path, target, single_b, tmp_count, rc;
    in_count = 0;
    opt_c = 0;
    opt_S = 0;
    out_path = 0;

    i = 1;
    while(i < argc) {
        arg = argv[i];
        if(strncmp(arg, "-c", 3) == 0) { opt_c = 1; }
        else if(strncmp(arg, "-S", 3) == 0) { opt_S = 1; }
        else if(strncmp(arg, "-o", 3) == 0) {
            i = i + 1;
            if(i >= argc) { printf("Missing filename after -o*n"); return(1); }
            out_path = argv[i];
        }
        else if(b_char(arg, 0) == 45) { printf("Unknown option '%s'*n", arg); return(1); }
        else {
            if(in_count >= MAX_INPUTS) { printf("Too many input files*n"); return(1); }
            in_files[in_count] = arg;
            in_count = in_count + 1;
        }
        i = i + 1;
    }

    if(in_count == 0) { printf("Usage: %s [-c|-S] file.b ... [-o out]*n", argv[0]); return(1); }
    if(opt_c & opt_S) { printf("Cannot combine -c and -S*n"); return(1); }

    /* LEGACY POSITIONAL OUTPUT: bc.exe file.b out.exe (USED BY bootstrap.ps1) */
    if(opt_c == 0 & opt_S == 0 & out_path == 0 & in_count == 2) {
        if(has_ext(in_files[0], ".b")) {
            if(is_input_file(in_files[1]) == 0) { out_path = in_files[1]; in_count = 1; }
        }
    }

    if((opt_c | opt_S) & out_path != 0 & in_count > 1) {
        printf("Cannot specify -o with multiple files in -c/-S mode*n"); return(1);
    }

    /* MODE -S: EMIT ASSEMBLY ONLY (NO RUNTIME, NO GCC) */
    if(opt_S) {
        i = 0;
        while(i < in_count) {
            if(has_ext(in_files[i], ".b") == 0) {
                printf("Expected .b input for -S, got '%s'*n", in_files[i]); return(1); 
            }
            if(out_path != 0) { target = out_path; }
            else {
                make_default_out(in_files[i], ".s", out_name_buf, 512);
                target = out_name_buf;
            }
            compile_b_file(in_files[i], target);
            i = i + 1;
        }
        return(0);
    }

    /* MODE -c: COMPILE EACH .b TO SEPARATE .o OBJECT (NO RUNTIME) */
    if(opt_c) {
        i = 0;
        while(i < in_count) {
            if(has_ext(in_files[i], ".b") == 0) {
                printf("Expected .b input for -c, got '%s'*n", in_files[i]); return(1); 
            }
            sprintf(tmp_name_buf, "_bc_%lld.s", i);
            compile_b_file(in_files[i], tmp_name_buf);
            if(out_path != 0) { target = out_path; }
            else {
                make_default_out(in_files[i], ".o", out_name_buf, 512);
                target = out_name_buf;
            }
            strcpy(cmd_buf, "gcc -c");
            append_quoted(cmd_buf, MAX_CMD, tmp_name_buf);
            append_str(cmd_buf, MAX_CMD, " -o");
            append_quoted(cmd_buf, MAX_CMD, target);
            rc = system(cmd_buf);
            remove(tmp_name_buf);
            if(rc != 0) { printf("Assembler failed*n"); return(1); }
            i = i + 1;
        }
        return(0);
    }

    /* LINK MODE: COMPILE .b UNITS, EMIT SHARED RUNTIME ONCE, LINK ALL INPUTS */
    if(out_path == 0) { out_path = "out.exe"; }
    single_b = 0;
    if(in_count == 1) { if(has_ext(in_files[0], ".b")) { single_b = 1; } }
    strcpy(cmd_buf, "gcc");
    tmp_count = 0;
    i = 0;
    while(i < in_count) {
        if(has_ext(in_files[i], ".b")) {
            if(single_b) {
                compile_b_file(in_files[i], "out.s");
                append_quoted(cmd_buf, MAX_CMD, "out.s");
            }
            else {
                sprintf(tmp_name_buf, "_bc_%lld.s", tmp_count);
                compile_b_file(in_files[i], tmp_name_buf);
                append_quoted(cmd_buf, MAX_CMD, tmp_name_buf);
                tmp_count = tmp_count + 1;
            }
        }
        else { append_quoted(cmd_buf, MAX_CMD, in_files[i]); }
        i = i + 1;
    }

    emit_runtime("_b_rt.s");
    append_quoted(cmd_buf, MAX_CMD, "_b_rt.s");
    append_str(cmd_buf, MAX_CMD, " -o");
    append_quoted(cmd_buf, MAX_CMD, out_path);
    rc = system(cmd_buf);
    remove("_b_rt.s");
    
    i = 0;
    while(i < tmp_count) {
        sprintf(tmp_name_buf, "_bc_%lld.s", i);
        remove(tmp_name_buf);
        i = i + 1;
    }

    if(rc != 0) { printf("Assembler/Linker failed*n"); return(1); }
    return(0);
}