#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdint.h>
#include <stdbool.h>

#define MAX_IDENT 64 // INCLUDING '\0'
#define MAX_VARS 256
#define MAX_STR 4096

#define TOK_EOF 0
#define TOK_ERROR 999 // OUTSIDE ASCII RANGE, NO COLLISION

// MULTI-CHAR TOKENS (0..255 RESERVED FOR SINGLE-CHAR ASCII)
#define TOK_AUTO 256
#define TOK_EXTRN 257
#define TOK_RETURN 258
#define TOK_IDENT 259
#define TOK_NUM 260
#define TOK_EQ 261   // ==
#define TOK_NEQ 262   // !=
#define TOK_LE 263   // <=
#define TOK_GE 264   // >=
#define TOK_IF 265
#define TOK_ELSE 266
#define TOK_WHILE 267

#define TOK_COMMA ','
#define TOK_SEMICOLON ';'
#define TOK_LPAREN '('
#define TOK_RPAREN ')'
#define TOK_LBRACE '{'
#define TOK_RBRACE '}'
#define TOK_LBRACK '['
#define TOK_RBRACK ']'
#define TOK_EQUALS '='
#define TOK_PLUS '+'
#define TOK_MINUS '-'
#define TOK_STAR '*'
#define TOK_SLASH '/'
#define TOK_PERCENT '%'
#define TOK_LT  '<'
#define TOK_GT  '>'
#define TOK_NOT '!'
#define TOK_OR  '|'
#define TOK_AND '&'
#define TOK_SQT '\''
#define TOK_STR '"'

// --------------------------------------------------
// LEXER
static const char *seek;
static uint32_t tok;
static uint64_t tok_val; // ONLY ON TOK_NUM AND TOK_SQT
static char tok_str[MAX_IDENT]; // ONLY VALID ON TOK_IDENT
static char str_buf[MAX_STR]; // ONLY VALID ON TOK_STR
static int str_len;

// READS ONE CHAR (HANDLING B'S '*' ESCAPES) AND ADVANCES seek
static uint8_t read_b_char(void) {
    if(*seek == '*') {
        seek++;
        if(*seek == '\0') { fprintf(stderr, "Unterminated escape sequence\n"); exit(1); }
        uint8_t c = (uint8_t)*seek++;
        switch(c) {
            case '0': return '\0';
            case 'e': return 0x04; // B EOT
            case '(': return '{';
            case ')': return '}';
            case 't': return '\t';
            case 'n': return '\n';
            case 'r': return '\r';
            default:  return c;    // **, *', *", ETC.
        }
    }
    return (uint8_t)*seek++;
}

static inline uint32_t tokenize(void) {
    uint32_t word;

    while(true) {
        while(isspace((unsigned char)*seek)) { seek++;} // WHITE CHARACTERS
        if(*seek == '/' && seek[1] == '*') { seek+=2; // SKIP OPENING /*
            while(*seek != '\0' && !(*seek == '*' && seek[1] == '/')) { seek++; }
            if(*seek == '\0') { fprintf(stderr, "Unterminated comment\n"); exit(1); }
            seek += 2; // SKIP CLOSING */
        } else { break; }
    }

    if(*seek == '\0') { word = TOK_EOF; } // END OF STRING

    // NUMBERS
    else if(isdigit((unsigned char)*seek)) {
        tok_val = 0;
        while(*seek >= '0' && *seek <= '9') { 
            tok_val = tok_val * 10 + (*seek - '0');
            seek++; 
        }
        word = TOK_NUM;
    }

    // LETTERS IN ASCII
    else if((*seek >= 'a' && *seek <= 'z') || (*seek >= 'A' && *seek <= 'Z') || *seek == '_') {
        int i = 0;
        while((*seek >= 'a' && *seek <= 'z') || (*seek >= 'A' && *seek <= 'Z') || (*seek >= '0' && *seek <= '9') || *seek == '_') { 
            if(i < (int)sizeof(tok_str) -1) tok_str[i++] = *seek;
            seek++; 
        }
        tok_str[i] = '\0';

        // KEYWORDS
        if(strncmp(tok_str, "auto", strlen("auto") + 1) == 0) { word = TOK_AUTO; } 
        else if(strncmp(tok_str, "extrn", strlen("extrn") + 1) == 0) { word = TOK_EXTRN; }
        else if(strncmp(tok_str, "return", strlen("return") + 1) == 0) { word = TOK_RETURN; }
        else if(strncmp(tok_str, "if", strlen("if") + 1) == 0) { word = TOK_IF; }
        else if(strncmp(tok_str, "else", strlen("else") + 1) == 0) { word = TOK_ELSE; }
        else if(strncmp(tok_str, "while", strlen("while") + 1) == 0) { word = TOK_WHILE; }

        // ELSE IDENTIFIER
        else { word = TOK_IDENT; }
    }

    // PUNCTUATORS
    else if(*seek == ',') { word = TOK_COMMA; seek++; }
    else if(*seek == ';') { word = TOK_SEMICOLON; seek++; }
    else if(*seek == '(') { word = TOK_LPAREN; seek++; }
    else if(*seek == ')') { word = TOK_RPAREN; seek++; }
    else if(*seek == '{') { word = TOK_LBRACE; seek++; }
    else if(*seek == '}') { word = TOK_RBRACE; seek++; }
    else if(*seek == '[') { word = TOK_LBRACK; seek++; }
    else if(*seek == ']') { word = TOK_RBRACK; seek++; }

    // CHARACTER CONSTANTS (UP TO 8 CHARS PER 64-BIT WORD)
    else if(*seek == '\'') {
        seek++;
        tok_val = 0;
        int chars = 0;
        while(*seek != '\'' && *seek != '\0') {
            if(chars >= 8) { fprintf(stderr, "Character constant too long\n"); exit(1); }
            tok_val = (tok_val << 8) | read_b_char();
            chars++;
        }
        if(*seek != '\'') { fprintf(stderr, "Unterminated character constant\n"); exit(1); }
        if(chars == 0) { fprintf(stderr, "Empty character constant\n"); exit(1); }
        seek++;
        word = TOK_SQT;
    }

    // STRING LITERALS
    else if(*seek == '"') {
        seek++;
        str_len = 0;
        while(*seek != '"' && *seek != '\0') {
            uint8_t c = read_b_char();
            if(str_len >= MAX_STR - 1) { fprintf(stderr, "String literal too long\n"); exit(1); }
            str_buf[str_len++] = (char)c;
        }
        if(*seek != '"') { fprintf(stderr, "Unterminated string literal\n"); exit(1); }
        seek++;
        word = TOK_STR;
    }

    // ARITHMETIC OPERATORS
    else if(*seek == '+') { word = TOK_PLUS; seek++; }
    else if(*seek == '-') { word = TOK_MINUS; seek++; }
    else if(*seek == '*') { word = TOK_STAR; seek++; }
    else if(*seek == '/') { word = TOK_SLASH; seek++; }
    else if(*seek == '%') { word = TOK_PERCENT; seek++; }

    // ASSIGNMENT AND COMPARISON OPERATORS
    else if(*seek == '=') {
        if(seek[1] == '=') { word = TOK_EQ; seek += 2; }
        else { word = TOK_EQUALS; seek++; }
    }
    else if(*seek == '!') {
        if(seek[1] == '=') { word = TOK_NEQ; seek += 2; }
        else { word = TOK_NOT; seek++; }
    }
    else if(*seek == '<') {
        if(seek[1] == '=') { word = TOK_LE; seek += 2; }
        else { word = TOK_LT; seek++; }
    }
    else if(*seek == '>') {
        if(seek[1] == '=') { word = TOK_GE; seek += 2; }
        else { word = TOK_GT; seek++; }
    }

    // LOGICAL OPERATORS
    else if(*seek == '|') { word = TOK_OR; seek++; }
    else if(*seek == '&') { word = TOK_AND; seek++; } 

    // ELSE EVERYTHING THAT IS NOT ABOVE IS ERROR
    else {
        word = TOK_ERROR;
        seek++;
        while(((unsigned char)*seek & 0xC0) == 0x80) seek++;  // SKIP UTF-8 CONTINUATION BYTES (10xxxxxx)
    }

    return word;
}

static void next_token(void) { tok = tokenize(); }

// --------------------------------------------------
// SYMBOL TABLE & SEMANTIC HELPERS
static bool var_is_extrn[MAX_VARS];
static char var_names[MAX_VARS][MAX_IDENT];
static int var_offset[MAX_VARS];
static int var_count = 0;
static int auto_count = 0;
static int label_id = 0;
static int stack_depth = 0; // TRACKS 8B PUSHES FOR 16B %rsp ALIGNMENT IN CALLS

// USES CURRENT tok_str AS VARIABLE NAME
static void add_var(bool is_extrn) {
    int i = 0;
    while(i < var_count) {
        if(strncmp(var_names[i], tok_str, sizeof(var_names[0]) - 1) == 0) {
            fprintf(stderr, "Duplicated variable '%s'\n", tok_str); exit(1);
        }
        i++;
    }

    if (var_count >= MAX_VARS) { fprintf(stderr, "Too many variables\n"); exit(1); }
    strncpy(var_names[var_count], tok_str, sizeof(var_names[0]) - 1);
    var_names[var_count][sizeof(var_names[0]) - 1] = '\0';
    
    // EXTRN: NO STACK SLOT, AUTO: 8 BYTES BELOW FRAME POINTER (COUNTED BY AUTO_COUNT)
    var_is_extrn[var_count] = is_extrn;
    if(is_extrn) { var_offset[var_count] = 0; }
    else { 
        if(auto_count >= MAX_VARS) { fprintf(stderr, "Too many local stack slots\n"); exit(1); }
        var_offset[var_count] = -(++auto_count) * 8; 
    }
    var_count++;
}

static int find_var_idx(const char *name) {
    int i = 0;
    while(i < var_count) {
        if(strncmp(var_names[i], name, strlen(name) + 1) == 0) { return i; }
        i++;
    }
    fprintf(stderr, "Unknown variable '%s'\n", name); exit(1);
}

static void clear_stack(void) { var_count = 0; auto_count = 0; stack_depth = 0; } // DOES NOT CLEAR THE MEMORY

static int new_label(void) { return label_id++; }

// --------------------------------------------------
// PARSER & CODE GENERATION
static FILE *out;

static void emit_push(const char *reg) {
    fprintf(out, "\tpushq %s\n", reg);
    stack_depth++;
}

static void emit_pop(const char *reg) {
    fprintf(out, "\tpopq %s\n", reg);
    stack_depth--;
}

static const char *tok_name(uint32_t t) {
    static char buf[2]; // STATIC BUFFER: DO NOT CALL TWICE IN ONE PRINTF

    switch(t) {
        case TOK_EOF: return "EOF";
        case TOK_ERROR: return "ERROR";
        case TOK_AUTO: return "auto";
        case TOK_EXTRN: return "extrn";
        case TOK_RETURN: return "return";
        case TOK_IDENT: return "identifier";
        case TOK_NUM: return "number";
        case TOK_EQ: return "==";
        case TOK_NEQ: return "!=";
        case TOK_LE: return "<=";
        case TOK_GE: return ">=";
        case TOK_IF: return "if";
        case TOK_ELSE: return "else";
        case TOK_WHILE: return "while";
        case TOK_SQT: return "character constant";
        case TOK_STR: return "string";
    }

    buf[0] = (char)t; // PUNCTUATORS ARE THEIR OWN ASCII CODE
    buf[1] = '\0';
    return buf;
}

static void expect_token(uint32_t e) {
    if(tok != e) {
        fprintf(stderr, "Expected token %s ", tok_name(e));
        fprintf(stderr, "got token %s\n", tok_name(tok));
        exit(1); 
    }
    next_token();
}

// LEFT IN %rax, RIGHT IN %rcx, RESULT IN %rax
static void emit_binoper(uint32_t oper) {
    switch(oper) {
        case TOK_PLUS:
            fprintf(out, "\taddq %%rcx, %%rax\n");    
            break;

        case TOK_MINUS:
            fprintf(out, "\tsubq %%rcx, %%rax\n");
            break;

        case TOK_STAR:
            fprintf(out, "\timulq %%rcx, %%rax\n");
            break;

        case TOK_SLASH:
            fprintf(out, "\tcqto\n\tidivq %%rcx\n");
            break;

        case TOK_PERCENT:
            fprintf(out, "\tcqto\n\tidivq %%rcx\n\tmovq %%rdx, %%rax\n");
            break;

        // SIGNED COMPARISONS -> 0 OR 1 IN %rax
        case TOK_EQ:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsete %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_NEQ:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsetne %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_LT:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsetl %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_GT:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsetg %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_LE:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsetle %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_GE:
            fprintf(out, "\tcmpq %%rcx, %%rax\n\tsetge %%al\n\tmovzbq %%al, %%rax\n");
            break;

        case TOK_AND:
            fprintf(out, "\tandq %%rcx, %%rax\n");
            break;

        case TOK_OR:
            fprintf(out, "\torq %%rcx, %%rax\n");
            break;

        default:
            fprintf(stderr, "Unknown operator %s\n", tok_name(oper)); exit(1);
    }
}

static void bitwise(void);

// WINDOWS X64 ABI: EVALUATE ARGS ON STACK SO NESTED CALLS DON'T CLOBBER %rcx-%r9
static void emit_call(const char *name) {
    const char *args_registers[4] = { "%rcx", "%rdx", "%r8", "%r9" };    
    int argc = 0;

    expect_token(TOK_LPAREN);
    if(tok != TOK_RPAREN) {
        while(true) {
            if(argc >= 4) { fprintf(stderr, "Too many arguments in call to '%s'\n", name); exit(1); }
            bitwise();
            emit_push("%rax");
            argc++;
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { break; }
        }
    }
    expect_token(TOK_RPAREN);

    int i = argc - 1;
    while(i >= 0) {
        emit_pop(args_registers[i]);
        i--;
    }
    
    // 32B WINDOWS X64 SHADOW SPACE + 8B PAD IF %rsp IS MISALIGNED
    int pad = (stack_depth % 2 != 0) ? 40 : 32;
    fprintf(out, "\tsubq $%d, %%rsp\n", pad);
    fprintf(out, "\tcall %s\n", name);
    fprintf(out, "\taddq $%d, %%rsp\n", pad);
}

static void parse_factor(void) {
    if(tok == TOK_NUM) {
        fprintf(out, "\tmovabsq $%llu, %%rax\n", (unsigned long long)tok_val); expect_token(TOK_NUM);
    }
    else if(tok == TOK_LPAREN) {
        expect_token(TOK_LPAREN);
        bitwise();
        expect_token(TOK_RPAREN);
    }
    else if(tok == TOK_MINUS) {
        expect_token(TOK_MINUS);
        parse_factor();
        fprintf(out, "\tnegq %%rax\n");
    }
    else if(tok == TOK_NOT) {
        expect_token(TOK_NOT);
        parse_factor();
        fprintf(out, "\tcmpq $0, %%rax\n\tsete %%al\n\tmovzbq %%al, %%rax\n");
    }
    else if(tok == TOK_IDENT) {
        char name[MAX_IDENT];
        strncpy(name, tok_str, sizeof(name) - 1);
        name[sizeof(name) - 1] = '\0';
        expect_token(TOK_IDENT);
        if(tok == TOK_LPAREN) { emit_call(name); }
        else {
            int idx = find_var_idx(name);
            if(var_is_extrn[idx]) fprintf(out, "\tmovq %s(%%rip), %%rax\n", var_names[idx]);
            else fprintf(out, "\tmovq %d(%%rbp), %%rax\n", var_offset[idx]);         
        }
    }
    else if(tok == TOK_SQT) {
        fprintf(out, "\tmovabsq $%llu, %%rax\n", (unsigned long long)tok_val);
        expect_token(TOK_SQT);
    }
    else if(tok == TOK_STR) {
        // EMIT NULL-TERMINATED BYTES IN .rodata AND LOAD ADDRESS
        int i = 0;
        int str_lbl = new_label();
        fprintf(out, "\t.section .rodata\n.L%d:\n\t.byte ", str_lbl);
        while(i < str_len) {
            fprintf(out, "%d, ", (unsigned char)str_buf[i]);
            i++;
        }
        fprintf(out, "0\n\t.text\n");
        fprintf(out, "\tleaq .L%d(%%rip), %%rax\n", str_lbl);
        expect_token(TOK_STR);
    }
    else if(tok == TOK_STAR) {
        expect_token(TOK_STAR);
        parse_factor();
        fprintf(out, "\tmovq (%%rax), %%rax\n");
    }
    else if(tok == TOK_AND) {
        expect_token(TOK_AND);
        char name[MAX_IDENT];
        strncpy(name, tok_str, sizeof(name) - 1);
        name[sizeof(name) - 1] = '\0';
        expect_token(TOK_IDENT);
        int idx = find_var_idx(name);

        if(tok == TOK_LBRACK) {
            if(var_is_extrn[idx]) fprintf(out, "\tmovq %s(%%rip), %%rax\n", var_names[idx]);
            else fprintf(out, "\tmovq %d(%%rbp), %%rax\n", var_offset[idx]);

            while(tok == TOK_LBRACK) {
                expect_token(TOK_LBRACK);
                emit_push("%rax");
                bitwise();
                expect_token(TOK_RBRACK);
                emit_pop("%rcx");
                if(tok == TOK_LBRACK) {
                    fprintf(out, "\tmovq (%%rcx, %%rax, 8), %%rax\n");
                } else {
                    fprintf(out, "\tleaq (%%rcx, %%rax, 8), %%rax\n");
                }
            }
        }
        else {
            if(var_is_extrn[idx]) fprintf(out, "\tleaq %s(%%rip), %%rax\n", var_names[idx]);
            else fprintf(out, "\tleaq %d(%%rbp), %%rax\n", var_offset[idx]);
        }
    }
    else {
        fprintf(stderr, "Expected expression, got token %s\n", tok_name(tok)); exit(1);
    }
    // POSTFIX SUBSCRIPT: BASE[IDX] -> *(BASE + IDX * 8)
    while(tok == TOK_LBRACK) {
        expect_token(TOK_LBRACK);
        emit_push("%rax");
        bitwise();
        expect_token(TOK_RBRACK);
        emit_pop("%rcx");
        fprintf(out, "\tmovq (%%rcx, %%rax, 8), %%rax\n");
    }
}

static void parse_term(void) {
    parse_factor();
    while(tok == TOK_STAR || tok == TOK_SLASH || tok == TOK_PERCENT) {
        uint32_t oper = tok;
        expect_token(oper);
        emit_push("%rax");
        parse_factor();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
}

static void parse_expression(void) {
    parse_term();
    while(tok == TOK_PLUS || tok == TOK_MINUS) {
        uint32_t oper = tok;
        expect_token(oper);
        emit_push("%rax");
        parse_term();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
}

// EVALUATES EXPRESSION AND LEAVES RESULT IN %rax
static void parse_comparison(void) {
    parse_expression();
    while(tok == TOK_LT || tok == TOK_GT || tok == TOK_LE || tok == TOK_GE) {
        uint32_t oper = tok;
        expect_token(oper);
        emit_push("%rax");
        parse_expression();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
}

static void parse_equality(void) {
    parse_comparison();
    while(tok == TOK_EQ || tok == TOK_NEQ) {
        uint32_t oper = tok;
        expect_token(oper);
        emit_push("%rax");
        parse_comparison();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(oper);
    }
}

static void parse_bitwise_and(void) {
    parse_equality();
    while(tok == TOK_AND) {
        expect_token(TOK_AND);
        emit_push("%rax");
        parse_equality();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(TOK_AND);
    }
}

static void parse_bitwise_or(void) {
    parse_bitwise_and();
    while(tok == TOK_OR) {
        expect_token(TOK_OR);
        emit_push("%rax");
        parse_bitwise_and();
        fprintf(out, "\tmovq %%rax, %%rcx\n");
        emit_pop("%rax");
        emit_binoper(TOK_OR);
    }
}

// TOP-LEVEL EXPRESSION ENTRY POINT
static void bitwise(void) { parse_bitwise_or(); }

static int return_lbl; // EPILOGUE TARGET FOR ALL RETURNS IN CURRENT FUNCTION

static void parse_statement(void) {
    if(tok == TOK_LBRACE) {
        expect_token(TOK_LBRACE);
        while(tok != TOK_RBRACE && tok != TOK_EOF) { parse_statement(); }
        expect_token(TOK_RBRACE);
    }
    else if(tok == TOK_RETURN) {
        expect_token(TOK_RETURN);
        if(tok == TOK_SEMICOLON) {
            expect_token(TOK_SEMICOLON);
            fprintf(out, "\tjmp .L%d\n", return_lbl);
            return;
        }
        expect_token(TOK_LPAREN);
        bitwise();
        expect_token(TOK_RPAREN);
        expect_token(TOK_SEMICOLON);
        fprintf(out, "\tjmp .L%d\n", return_lbl);
    }
    else if(tok == TOK_EXTRN) {
        expect_token(TOK_EXTRN);
        if(tok == TOK_IDENT) add_var(true);
        expect_token(TOK_IDENT);
        while(tok == TOK_COMMA) {
            expect_token(TOK_COMMA);
            if(tok == TOK_IDENT) add_var(true);
            expect_token(TOK_IDENT);
        }
        expect_token(TOK_SEMICOLON);        
    }
    else if(tok == TOK_AUTO) {
        expect_token(TOK_AUTO);
        while(true) {
            if (tok == TOK_IDENT) 
                add_var(false);
            expect_token(TOK_IDENT);
            int var_idx = var_count - 1;
            if(tok == TOK_LBRACK) {
                // B VECTOR: ALLOCATE N WORDS ON STACK AND STORE BASE POINTER IN VAR SLOT
                expect_token(TOK_LBRACK);
                if (tok != TOK_NUM || tok_val == 0 || tok_val > MAX_VARS) {
                    fprintf(stderr, "Invalid array size\n"); exit(1);
                }
                int count = (unsigned long long)tok_val;
                expect_token(TOK_NUM);
                expect_token(TOK_RBRACK);
                if (auto_count + count > MAX_VARS) {
                    fprintf(stderr, "Too many local variables/array elements\n"); exit(1);
                }
                auto_count += count;
                int data_offset = -auto_count * 8;
                fprintf(out, "\tleaq %d(%%rbp), %%rax\n", data_offset);
                fprintf(out, "\tmovq %%rax, %d(%%rbp)\n", var_offset[var_idx]);
            }
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { break; }
        }
        expect_token(TOK_SEMICOLON);
    }
    else if(tok == TOK_STAR) {
        expect_token(TOK_STAR);
        parse_factor();
        emit_push("%rax");
        expect_token(TOK_EQUALS);
        bitwise();
        emit_pop("%rcx");
        fprintf(out, "\tmovq %%rax, (%%rcx)\n");
        expect_token(TOK_SEMICOLON);
    }
    else if(tok == TOK_IDENT) {
        char name[MAX_IDENT];
        strncpy(name, tok_str, sizeof(name) - 1);
        name[sizeof(name) - 1] = '\0';
        expect_token(TOK_IDENT);
        if(tok == TOK_LPAREN) {
            emit_call(name);
            expect_token(TOK_SEMICOLON);
        }
        else if(tok == TOK_LBRACK) {
            int idx = find_var_idx(name);
            if(var_is_extrn[idx]) fprintf(out, "\tmovq %s(%%rip), %%rax\n", var_names[idx]);
            else fprintf(out, "\tmovq %d(%%rbp), %%rax\n", var_offset[idx]);

            while(tok == TOK_LBRACK) {
                expect_token(TOK_LBRACK);
                emit_push("%rax");
                bitwise();
                expect_token(TOK_RBRACK);
                emit_pop("%rcx");
                if(tok == TOK_LBRACK) {
                    fprintf(out, "\tmovq (%%rcx, %%rax, 8), %%rax\n");
                } else {
                    fprintf(out, "\tleaq (%%rcx, %%rax, 8), %%rax\n");
                }
            }
            emit_push("%rax");
            expect_token(TOK_EQUALS);
            bitwise();
            emit_pop("%rcx");
            fprintf(out, "\tmovq %%rax, (%%rcx)\n");
            expect_token(TOK_SEMICOLON);
        }
        else {
            int idx = find_var_idx(name);
            expect_token(TOK_EQUALS);
            bitwise();
            if(var_is_extrn[idx]) { fprintf(out, "\tmovq %%rax, %s(%%rip)\n", var_names[idx]); }
            else { fprintf(out, "\tmovq %%rax, %d(%%rbp)\n", var_offset[idx]); }
            expect_token(TOK_SEMICOLON);
        }
    }
    else if(tok == TOK_IF) {
        int else_lbl = new_label();
        expect_token(TOK_IF);
        expect_token(TOK_LPAREN);
        bitwise();
        expect_token(TOK_RPAREN);
        fprintf(out, "\tcmpq $0, %%rax\n\tje .L%d\n", else_lbl);
        parse_statement();
        
        if(tok == TOK_ELSE) {
            int end_lbl = new_label();
            expect_token(TOK_ELSE);
            fprintf(out, "\tjmp .L%d\n", end_lbl);
            fprintf(out, ".L%d:\n", else_lbl);
            parse_statement();
            fprintf(out, ".L%d:\n", end_lbl);
        }
        else {
            fprintf(out, ".L%d:\n", else_lbl);
        }
    }
    else if(tok == TOK_WHILE) {
        int start_lbl = new_label();
        int end_lbl = new_label();
        expect_token(TOK_WHILE);
        expect_token(TOK_LPAREN);
        fprintf(out, ".L%d:\n", start_lbl);
        bitwise();
        expect_token(TOK_RPAREN);
        fprintf(out, "\tcmpq $0, %%rax\n\tje .L%d\n", end_lbl);
        parse_statement();
        fprintf(out, "\tjmp .L%d\n", start_lbl);
        fprintf(out, ".L%d:\n", end_lbl);
    }
    else {
        fprintf(stderr, "Unknown statement, got token %s\n", tok_name(tok)); exit(1);
    }
}

// WINDOWS X64 ABI: SPILL INCOMING %rcx, %rdx, %r8, %r9 TO LOCAL STACK SLOTS
static void parse_params(void) {
    const char *args_registers[4] = { "%rcx", "%rdx", "%r8", "%r9" };
    int prm_count = 0;

    if(tok != TOK_RPAREN) {
        while(true) {
            if(prm_count >= 4) { fprintf(stderr, "Too many parameters\n"); exit(1); }
            if(tok == TOK_IDENT) { add_var(false); }
            expect_token(TOK_IDENT);
            fprintf(out, "\tmovq %s, %d(%%rbp)\n", args_registers[prm_count], var_offset[var_count - 1]);
            prm_count++;
            if(tok == TOK_COMMA) { expect_token(TOK_COMMA); }
            else { break; }
        }
    }
}

static void parse_function(void) {
    return_lbl = new_label();
    expect_token(TOK_LPAREN);
    parse_params();
    expect_token(TOK_RPAREN);
    expect_token(TOK_LBRACE);
    while(tok != TOK_RBRACE && tok != TOK_EOF) { parse_statement(); }
    expect_token(TOK_RBRACE);
    fprintf(out, ".L%d:\n\tmovq %%rbp, %%rsp\n\tpopq %%rbp\n\tret\n", return_lbl);
    clear_stack();
}

static void parse_toplevel(void) {
    char name[MAX_IDENT];
    strcpy(name, tok_str);
    expect_token(TOK_IDENT);

    if(tok == TOK_LPAREN) {
        // FUNCTION
        fprintf(out, "\t.text\n\t.globl %s\n%s:\n", name, name);
        // PROLOGUE: 2048B (MAX_VARS * 8, 16B ALIGNED); SHADOW SPACE ALLOCATED PER CALL
        fprintf(out, "\tpushq %%rbp\n\tmovq %%rsp, %%rbp\n\tsubq $2048, %%rsp\n");
        parse_function();
    }
    else if(tok == TOK_NUM) {
        fprintf(out, "\t.data\n\t.globl %s\n%s:\n\t.quad %llu\n", name, name, (unsigned long long)tok_val);
        expect_token(TOK_NUM);
        expect_token(TOK_SEMICOLON);
    }
    else if(tok == TOK_LBRACK) {
        // B GLOBAL VECTOR: POINTER WORD FOLLOWED BY ZEROED ELEMENT STORAGE
        expect_token(TOK_LBRACK);
        if(tok != TOK_NUM || tok_val == 0) { fprintf(stderr, "Invalid global array size\n"); exit(1); }
        uint64_t count = tok_val;
        expect_token(TOK_NUM);
        expect_token(TOK_RBRACK);
        expect_token(TOK_SEMICOLON);
        int data_lbl = new_label();
        fprintf(out, "\t.data\n\t.globl %s\n%s:\n\t.quad .L%d\n.L%d:\n\t.zero %llu\n", name, name, data_lbl, data_lbl, (unsigned long long)(count * 8));
    }
    else {
        fprintf(stderr, "Expected (, [, or number after %s, got token %s\n", name, tok_name(tok));
        exit(1);
    }
}

static void parse_program(void) {
    // BYTE HELPERS FOR SELF-HOSTING (WINDOWS X64 ABI: %rcx=s, %rdx=i, %r8=c)
    fprintf(out, "\t.text\n\t.globl b_char\nb_char:\n\tmovzbq (%%rcx, %%rdx, 1), %%rax\n\tret\n");
    fprintf(out, "\t.globl b_lchar\nb_lchar:\n\tmovb %%r8b, (%%rcx, %%rdx, 1)\n\tmovzbq %%r8b, %%rax\n\tret\n");
    next_token();
    while(tok != TOK_EOF) { parse_toplevel(); }
}

// --------------------------------------------------
// FILE I/O & ASSEMBLER DRIVER
static char *read_file(const char *path) {
    FILE *f = fopen(path, "rb");
    if(!f) { fprintf(stderr, "Cannot open %s\n", path); exit(1); }
    
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);

    char *buff = malloc(size + 1);
    if(!buff) { fprintf(stderr, "Out of memory\n"); exit(1); }

    size_t i = fread(buff, 1, size, f);
    buff[i] = '\0'; // LEXER NEEDS END OF STRING
    fclose(f);
    
    return buff;
}

static void compile_asm(const char *asm_path, const char *out_path) {
    char cmd[512];
    int asm_p = snprintf(cmd, sizeof(cmd), "gcc \"%s\" -o \"%s\"", asm_path, out_path);
    if(asm_p < 0 || asm_p >= (int)sizeof(cmd)) { fprintf(stderr, "Path too long\n"); exit(1); }
    if(system(cmd) != 0) { fprintf(stderr, "Assembler/Linker failed\n"); exit(1); }
}

// --------------------------------------------------
// MAIN
int main(int argc, char **argv) {
    if(argc < 2) { fprintf(stderr, "Usage: %s file.b [out.exe]\n", argv[0]); return(1); }

    const char *out_exe = (argc >= 3) ? argv[2] : "out.exe";

    char *src = read_file(argv[1]);
    seek = src;

    out = fopen("out.s", "w");
    if(!out) { fprintf(stderr, "Cannot open out.s\n"); return(1); }
    parse_program();

    fclose(out);
    compile_asm("out.s", out_exe);
    free(src);
    // if (remove("out.s") != 0) { fprintf(stderr, "Remove of out.s failed\n"); }

    return 0;
}