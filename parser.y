%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ast.h"

Program* root = NULL;
extern int yylex();
extern int yylineno;

/* Forward declaration */
void yyerror(const char* s);
 
/* ==== yyerror definition ==== */
void yyerror(const char* s) {
  extern char* yytext;
  if (strstr(s, "syntax error")) {
    if (yytext && yytext[0] >= '0' && yytext[0] <= '9')
      fprintf(stderr, "Line %d: expected IDENT after 'let'\n", yylineno);
    else if (strcmp(yytext, "expect") == 0)
      fprintf(stderr, "Line %d: expected ';' after request\n", yylineno);
    else
      fprintf(stderr, "Line %d: syntax error near '%s'\n", yylineno, yytext);
  } else fprintf(stderr, "Line %d: %s\n", yylineno, s);
  exit(1);
}


/* ==== Constructors ==== */
#define NEW(T) (T*)malloc(sizeof(T)) // Used to allocate any struct easily.
Value* strVal(char*s){Value*v=NEW(Value);v->type=TYPE_STRING;v->sVal=s;return v;}
Value* intVal(int i){Value*v=NEW(Value);v->type=TYPE_INT;v->iVal=i;return v;}
Header* header(char*k,char*v,Header*n){Header*h=NEW(Header);h->key=k;h->value=v;h->next=n;return h;}
Config* config(char*b,Header*h){Config*c=NEW(Config);c->baseUrl=b;c->headers=h;return c;}
Let* let(char*n,Value*v,Let*x){Let*l=NEW(Let);l->name=n;l->val=v;l->next=x;return l;}
Request* req(RequestType t,char*p,Header*h,char*b){Request*r=NEW(Request);r->type=t;r->path=p;r->headers=h;r->body=b;return r;}
Assertion* aStat(int c){Assertion*a=NEW(Assertion);a->type=ASSERT_STATUS_EQUALS;a->val=intVal(c);return a;}
Assertion* aHead(AssertionType t,char*k,char*v){Assertion*a=NEW(Assertion);a->type=t;a->key=k;a->val=strVal(v);return a;}
Assertion* aBody(char*v){Assertion*a=NEW(Assertion);a->type=ASSERT_BODY_CONTAINS;a->val=strVal(v);return a;}
Stmt* stmtReq(Request*r,Stmt*n){Stmt*s=NEW(Stmt);s->type=REQ;s->node=r;s->next=n;return s;}
Stmt* stmtAssert(Assertion*a,Stmt*n){Stmt*s=NEW(Stmt);s->type=ASSERT;s->node=a;s->next=n;return s;}
Test* test(char*n,Stmt*s,Test*x){Test*t=NEW(Test);t->name=n;t->stmts=s;t->next=x;return t;}
Program* prog(Config*c,Let*l,Test*t){Program*p=NEW(Program);p->config=c;p->lets=l;p->tests=t;return p;}

/* ==== Substitution ==== */
// Performs variable replacement for patterns like "$user".
// It receives: original string s, and the linked-list of let declarations.
// Returns a *new allocated* string with substitutions done.

char* substitute(char*s,Let*l){
    if(!s)return NULL; char*o=strdup(s); // Start with a copy since we modify string
    for(;l;l=l->next){   // For each let node in the environment:
        char t[64],v[256]; // buffer to store "$name" // replacement value (literal integer or string)
        sprintf(t,"$%s",l->name);
        if(l->val->type==TYPE_INT)
            sprintf(v,"%d",l->val->iVal);
        else
            sprintf(v,"%s",l->val->sVal);
        char*p=strstr(o,t); // find first occurrence
        while(p){ // replace all occurrences
            char*tmp=malloc(strlen(o)-strlen(t)+strlen(v)+1);
            strncpy(tmp,o,p-o); tmp[p-o]='\0';   // Copy part before match
            strcat(tmp,v); strcat(tmp,p+strlen(t)); // Append replacement value and rest of original
            free(o); o=tmp; p=strstr(o,t); // search again
        }
    }
    return o;
}

/* ==== Code Generation ==== */
void generateCode(Program* p, const char* f) {
    FILE* out = fopen(f, "w");
    fprintf(out,
        "import org.junit.jupiter.api.*;\n"
        "import static org.junit.jupiter.api.Assertions.*;\n"
        "import java.net.http.*; import java.net.*; import java.time.Duration;\n"
        "import java.nio.charset.StandardCharsets; import java.util.*;\n\n"
        "public class GeneratedTests {\n"
        "  static String BASE = \"%s\";\n"
        "  static Map<String,String> DEFAULT_HEADERS = new HashMap<>();\n"
        "  static HttpClient client;\n\n"
        "  @BeforeAll\n"
        "  static void setup() {\n"
        "    client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();\n",
        p->config ? p->config->baseUrl : ""
    );

    for (Header* h = p->config ? p->config->headers : NULL; h; h = h->next)
        fprintf(out, "    DEFAULT_HEADERS.put(\"%s\",\"%s\");\n", h->key, h->value);
    fprintf(out, "  }\n\n");

    for (Test* t = p->tests; t; t = t->next) {
        fprintf(out, "  @Test\n  void test_%s() throws Exception {\n", t->name);

        Request* req = NULL; Assertion* asserts[20]; int ac = 0;
        for (Stmt* s = t->stmts; s; s = s->next)
            if (s->type == REQ) req = (Request*)s->node;
            else asserts[ac++] = (Assertion*)s->node;

        if (req) {
            char* path = substitute(req->path, p->lets);
            char* body = req->body ? substitute(req->body, p->lets) : NULL;

            if (body) {
                char* esc = malloc(strlen(body) * 2 + 1), *d = esc;
                for (char* s = body; *s; s++) {
                    if (*s == '"') { *d++ = '\\'; *d++ = '"'; }
                    else *d++ = *s;
                }
                *d = '\0'; free(body); body = esc;
            }

            fprintf(out,
                "    HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(BASE + \"%s\"))\n"
                "      .timeout(Duration.ofSeconds(10))\n", path);

           switch (req->type) {
              case REQ_GET:
                  fprintf(out, "      .GET();\n");
                  break;
              case REQ_DELETE:
                  fprintf(out, "      .DELETE();\n");
                  break;
              case REQ_POST:
                  if (req->body) {
                      fprintf(out, "      .POST(HttpRequest.BodyPublishers.ofString(\"%s\")); // From [body] block\n", body ? body : "");
                  } else {
                      fprintf(out, "      .POST(HttpRequest.BodyPublishers.noBody());\n");
                  }
                  break;
              case REQ_PUT:
                  if (req->body) {
                      fprintf(out, "      .PUT(HttpRequest.BodyPublishers.ofString(\"%s\")); // From [body] block\n", body ? body : "");
                  } else {
                      fprintf(out, "      .PUT(HttpRequest.BodyPublishers.noBody());\n");
                  }
                  break;
            }
            fprintf(out,
                "    for (var e: DEFAULT_HEADERS.entrySet()) b.header(e.getKey(), e.getValue());\n"
                "    HttpResponse<String> resp = client.send(b.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));\n\n");

            free(path); if (body) free(body);
        }

        for (int i = 0; i < ac; i++) {
            Assertion* a = asserts[i];
            switch (a->type) {
                case ASSERT_STATUS_EQUALS:
                    fprintf(out, "    assertEquals(%d, resp.statusCode());\n", a->val->iVal);
                    break;
                case ASSERT_HEADER_EQUALS:
                    fprintf(out, "    assertEquals(\"%s\", resp.headers().firstValue(\"%s\").orElse(\"\"));\n",
                            a->val->sVal, a->key);
                    break;
                case ASSERT_HEADER_CONTAINS:
                    fprintf(out, "    assertTrue(resp.headers().firstValue(\"%s\").orElse(\"\").contains(\"%s\"));\n",
                            a->key, a->val->sVal);
                    break;
                case ASSERT_BODY_CONTAINS: {
                    char* esc = malloc(strlen(a->val->sVal) * 2 + 1), *d = esc;
                    for (char* s = a->val->sVal; *s; s++) {
                        if (*s == '"') { *d++ = '\\'; *d++ = '"'; }
                        else *d++ = *s;
                    }
                    *d = '\0';
                    fprintf(out, "    assertTrue(resp.body().contains(\"%s\"));\n", esc);
                    free(esc);
                    break;
                }
            }
        }

        fprintf(out, "  }\n\n");
    }

    fprintf(out, "}\n");
    fclose(out);
}

int main(int ac,char**av){
 if(ac!=2){fprintf(stderr,"Usage: %s <input.test>\n",av[0]);return 1;}
 FILE*in=fopen(av[1],"r"); if(!in){fprintf(stderr,"Error: Cannot open %s\n",av[1]);return 1;}
 extern FILE*yyin; yyin=in; extern int yyparse();
 if(yyparse()!=0){fclose(in);return 1;}

 generateCode(root,"GeneratedTests.java");
 
 printf("Generated GeneratedTests.java\n");
 fclose(in); return 0;
}
%}

/* ==== Bison Declarations ==== */
%union {
 int iVal; char*sVal;
 Value* val; Header* header; Config* config; Let* let; Request* req;
 Assertion* assert; Stmt* stmt; Test* test;
}

%token <sVal> IDENT STRING
%token <iVal> NUMBER
%token CONFIG BASE_URL HEADER LET TEST GET POST PUT DELETE EXPECT STATUS BODY CONTAINS
%token LBRACE RBRACE LBRACKET RBRACKET EQUALS SEMICOLON 
%type <val> value
%type <header> header_list header_entry
%type <config> config_block
%type <let> let_decls let_stmt
%type <stmt> stmt_list stmt
%type <req> request_stmt
%type <assert> assertion_stmt
%type <test> test_block test_list
%type <sVal> body_block body_value base_url_decl
%start program

%%
program: config_block let_decls test_list {root=prog($1,$2,$3);}
       | let_decls test_list {root=prog(NULL,$1,$2);}
       | test_list {root=prog(NULL,NULL,$1);};

config_block: CONFIG LBRACE base_url_decl header_list RBRACE {$$=config($3,$4);};
base_url_decl: BASE_URL EQUALS STRING SEMICOLON {$$=$3;};
header_list: header_entry header_list {$1->next=$2;$$=$1;} | {$$=NULL;};
header_entry: HEADER STRING EQUALS STRING SEMICOLON {$$=header($2,$4,NULL);};
let_decls: let_stmt let_decls {$1->next=$2;$$=$1;} | {$$=NULL;};
let_stmt: LET IDENT EQUALS value SEMICOLON {
            if($2[0]>='0'&&$2[0]<='9'){fprintf(stderr,"Line %d: expected IDENT after 'let'\n",yylineno);exit(1);}
            $$=let($2,$4,NULL);
          };
value: STRING {$$=strVal($1);} | NUMBER {$$=intVal($1);};
test_list: test_block test_list {$1->next=$2;$$=$1;} | test_block {$$=$1;};
test_block: TEST IDENT LBRACE stmt_list RBRACE {$$=test($2,$4,NULL);}; 


stmt_list: stmt stmt_list {$1->next=$2;$$=$1;} | stmt {$$=$1;};
stmt: request_stmt {$$=stmtReq($1,NULL);} | assertion_stmt {$$=stmtAssert($1,NULL);};

body_value: STRING {$$=$1;}
          | NUMBER {fprintf(stderr,"Line %d: expected STRING after 'body ='\n",yylineno);exit(1);};
body_block: BODY EQUALS body_value SEMICOLON {$$=$3;};

request_stmt: GET STRING SEMICOLON {$$=req(REQ_GET,$2,NULL,NULL);}
            | DELETE STRING SEMICOLON {$$=req(REQ_DELETE,$2,NULL,NULL);}
            | POST STRING LBRACKET body_block RBRACKET {$$=req(REQ_POST,$2,NULL,$4);}
            | PUT STRING LBRACE body_block RBRACE {$$=req(REQ_PUT,$2,NULL,$4);};

assertion_stmt: EXPECT STATUS EQUALS NUMBER SEMICOLON {$$=aStat($4);}
              | EXPECT STATUS EQUALS STRING SEMICOLON {fprintf(stderr,"Line %d: expected NUMBER for status\n",yylineno);exit(1);}
              | EXPECT HEADER STRING EQUALS STRING SEMICOLON {$$=aHead(ASSERT_HEADER_EQUALS,$3,$5);}
              | EXPECT HEADER STRING CONTAINS STRING SEMICOLON {$$=aHead(ASSERT_HEADER_CONTAINS,$3,$5);}
              | EXPECT BODY CONTAINS STRING SEMICOLON {$$=aBody($4);};
%%