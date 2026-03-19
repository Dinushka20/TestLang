#ifndef AST_H
#define AST_H

typedef enum { TYPE_STRING, TYPE_INT } ValueType; // Value types available in the language: either a string or integer literal.

typedef enum { REQ_GET, REQ_POST, REQ_PUT, REQ_DELETE } RequestType; // Supported HTTP request types in DSL.

typedef enum { ASSERT_STATUS_EQUALS, ASSERT_HEADER_EQUALS, ASSERT_HEADER_CONTAINS, ASSERT_BODY_CONTAINS } AssertionType; // Supported assertion types: checking status, checking headers, checking body.

typedef struct Value { ValueType type; union { char* sVal; int iVal; }; } Value;
typedef struct Header { char* key, *value; struct Header* next; } Header; // Linked-list node for headers. Used in config block.
typedef struct Config { char* baseUrl; Header* headers; } Config; // Global config block: baseUrl and default headers.
typedef struct Let { char* name; Value* val; struct Let* next; } Let;  // Represents a variable declared via 'let'. // 'next' allows chaining for multiple lets.
typedef struct Request { RequestType type; char* path, *body; Header* headers; } Request; // Represents a HTTP request statement.
typedef struct Assertion { AssertionType type; char* key; Value* val; } Assertion; // Represents a single assertion inside a test.
typedef struct Stmt { enum { REQ, ASSERT } type; void* node; struct Stmt* next; } Stmt;
typedef struct Test { char* name; char*description; Stmt* stmts; struct Test* next; } Test;
typedef struct Program { Config* config; Let* lets; Test* tests; } Program; // Program root: config + let declarations + test blocks
#endif
