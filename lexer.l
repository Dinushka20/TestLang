%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ast.h"
#include "parser.tab.h"

int line_num = 1;
%}

%option noyywrap yylineno

DIGIT    [0-9]
LETTER   [a-zA-Z_]
ID       {LETTER}({LETTER}|{DIGIT})*
STRING   \"([^\"\\\n]|\\.)*\"
WS       [ \t\r]

%%
{WS}+           ;
\n              { line_num++; }
"//".*          ;

"config"        { return CONFIG; }
"base_url"      { return BASE_URL; }
"header"        { return HEADER; }
"let"           { return LET; }
"test"          { return TEST; }
"GET"           { return GET; }
"POST"          { return POST; }
"PUT"           { return PUT; }
"DELETE"        { return DELETE; }
"expect"        { return EXPECT; }
"status"        { return STATUS; }
"body"          { return BODY; }
"contains"      { return CONTAINS; }

"{"             { return LBRACE; }
"}"             { return RBRACE; }
"["             { return LBRACKET; }
"]"             { return RBRACKET; }
"="             { return EQUALS; }
";"             { return SEMICOLON; }

{DIGIT}+        { yylval.iVal = atoi(yytext); return NUMBER; }
{ID}            { yylval.sVal = strdup(yytext); return IDENT; }

{STRING} {
    char* s = strdup(yytext + 1);
    s[strlen(s) - 1] = '\0';
    for (char *src = s, *dst = s; (*dst++ = *src++); )
        if (*(src-1) == '\\' && *src == '"') { *(dst-1) = '"'; src++; }
    yylval.sVal = s; return STRING;
}

. { fprintf(stderr, "Line %d: Unexpected character '%s'\n", line_num, yytext); exit(1); }
%%
