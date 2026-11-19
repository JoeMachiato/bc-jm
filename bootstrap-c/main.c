#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdint.h>
#include <stdbool.h>

#define MAX_IDENT 64 // INCLUDING '\0'
#define MAX_VARS 256

#define TOK_EOF 0
#define TOK_ERROR 999 // OUTSIDE ASCII RANGE, NO COLLISION

// MULTI-CHAR TOKENS (0..255 RESERVED FOR SINGLE-CHAR ASCII)
#define TOK_AUTO 256
#define TOK_EXTRN 257
#define TOK_RETURN 258
#define TOK_IDENT 259
#define TOK_NUM 260

#define TOK_SEMICOLON ';'
#define TOK_LPAREN '('
#define TOK_RPAREN ')'
#define TOK_LBRACE '{'
#define TOK_RBRACE '}'
#define TOK_EQUALS '='
#define TOK_PLUS '+'
#define TOK_MINUS '-'
#define TOK_STAR '*'
#define TOK_SLASH '/'
#define TOK_PERCENT '%'

// --------------------------------------------------
// LEXER
static const char *seek;
static uint32_t tok;
static uint64_t tok_val; // ONLY ON TOK_NUM
static char tok_str[MAX_IDENT]; // ONLY VALID ON TOK_IDENT

static inline uint32_t tokenize(void) {
    uint32_t word;

    while(isspace((unsigned char)*seek)) { seek++;} // WHITE CHARACTERS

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

        // ELSE IDENTIFIER
        else { word = TOK_IDENT; }
    }

    // PUNCTUATORS
    else if(*seek == ';') { word = TOK_SEMICOLON; seek++; }
    else if(*seek == '(') { word = TOK_LPAREN; seek++; }
    else if(*seek == ')') { word = TOK_RPAREN; seek++; }
    else if(*seek == '{') { word = TOK_LBRACE; seek++; }
    else if(*seek == '}') { word = TOK_RBRACE; seek++; }

    // ASSIGNMENT OPERATORS
    else if(*seek == '=') { word = TOK_EQUALS; seek++; }

    // ARITHMETIC OPERATORS
    else if(*seek == '+') { word = TOK_PLUS; seek++; }
    else if(*seek == '-') { word = TOK_MINUS; seek++; }
    else if(*seek == '*') { word = TOK_STAR; seek++; }
    else if(*seek == '/') { word = TOK_SLASH; seek++; }
    else if(*seek == '%') { word = TOK_PERCENT; seek++; }

    // COMPARISON OPERATORS TBD

    // LOGICAL OPERATORS TBD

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
static char var_names[MAX_VARS][MAX_IDENT];
static int var_offset[MAX_VARS];
static int var_count = 0;
static int auto_count = 0;
static int label_id = 0;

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
    if(is_extrn) { var_offset[var_count] = 0; }
    else { var_offset[var_count] = -(++auto_count) * 8; }
    var_count++;
}

// USES CURRENT tok_str AS VARIABLE NAME
static int find_var(void) {
    int i = 0;
    while(i < var_count) {
        // ONLY 0..VAR_COUNT-1 IS VALID, OLD NAMES AFTER CLEAR_STACK STAY IN ARRAY
        if(strncmp(var_names[i], tok_str, strlen(tok_str) + 1) == 0) { return var_offset[i]; }
        i++;
    }
    fprintf(stderr, "Unknown variable '%s'\n", tok_str); exit(1);
}

static void clear_stack(void) { var_count = 0; auto_count = 0; } // DOES NOT CLEAR THE MEMORY

static int new_label(void) { return label_id++; }

// --------------------------------------------------
// PARSER & CODE GENERATION
/*
static void parse_program(FILE *out) {
    next_token();
    while(tok != TOK_EOF) {
        // TODO prosty, jednoprzebiegowy parser rekurencyjny bez AST, który od razu wypluwa gotowy kod asemblera do pliku
    }
}
*/
// --------------------------------------------------
// FILE I/O & ASSEMBLER DRIVER
// static char *read_file(const char *path);
// static void compile_asm(const char *asm_path, const char *out_path);


// --------------------------------------------------
// MAIN
int main(void) {
    seek = "auto x_1; ą return 42;";
    do {
        next_token();
        printf("tok=%u str=%s val=%llu\n", tok, tok_str, (unsigned long long)tok_val);
    } while (tok != TOK_EOF);

    strcpy(tok_str, "x");
    add_var(false);
    strcpy(tok_str, "ext_var");
    add_var(true);
    strcpy(tok_str, "y");
    add_var(false);

    strcpy(tok_str, "x");
    printf("x=%d\n", find_var());
    strcpy(tok_str, "ext_var");
    printf("ext_var=%d\n", find_var());
    strcpy(tok_str, "y");
    printf("y=%d\n", find_var());

    int l0 = new_label();
    int l1 = new_label();
    printf("labels=%d,%d\n", l0, l1);

    clear_stack();
    strcpy(tok_str, "x");
    add_var(false);
    printf("x_after_clear=%d\n", find_var());

    return 0;
}