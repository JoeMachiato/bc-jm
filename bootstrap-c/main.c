#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdint.h>

#define TOK_EOF 0
#define TOK_AUTO 256
#define TOK_EXTRN 257
#define TOK_RETURN 258
#define TOK_IDENT 259
#define TOK_NUM 260

// LEKSER
// PARSER & ANALIZA SEMANTYCZNA & GENERATOR KODU
// ASM & LINKER

const char *seek;
uint32_t tok;
uint64_t tok_val;
char tok_str[64];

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

    // ELSE EVERYTHING THAT IS NOT ABOVE
    else { word = (unsigned char)*seek++; }

    return word;
}

static inline void next_token(void) {
    tok = tokenize();
}

char *read_file(const char *path);
void parse_program(FILE *out);
void compile_asm(const char *asm_path, const char *out_path);

int main(void) {
    seek = "auto x_1; return 42;";
    do {
        next_token();
        printf("tok=%u str=%s val=%llu\n", tok, tok_str, (unsigned long long)tok_val);
    } while (tok != TOK_EOF);
    return 0;
}