### TestLang++ - Domain Specific Language for HTTP API Testing

**Project Information**

⦁	Course: SE2062 - Programming Paradigms
⦁	Student: IT23736450
⦁	Project: TestLang++ API Testing DSL Compiler


#### 1. Introduction

TestLang++ is a Domain Specific Language (DSL) for backend HTTP API testing. This project consists of a full compiler system that converts human-readable test specifications into executable Java test code. The compiler uses Flex for lexical analysis and Bison for syntactic analysis, reading .test source files and generating GeneratedTests.java - a fully functional JUnit 5 test class written using Java's HttpClient.

The application was created in VS Code and thoroughly tested against a modern Java 21 Spring Boot backend, ensuring compatibility with the Java ecosystem's latest long-term support release.

#### 2. Project Overview

TestLang++ provides a declarative syntax for defining comprehensive API test suites through several key language constructs:


**Configuration Management**

⦁	config Block: Optional global configuration for base URLs and default headers

```
config {
    base_url = "http://localhost:8080";
    header "Content-Type" = "application/json";
}
```

**Variable System**

⦁	let Statements: Global variable definitions that support string and integer types

```
let user = "admin";
let id = 42;
```
⦁	Variable substitution is done using a $variable syntax in paths and request bodies

```
GET "/api/users/$id";
```

**Test Organization**

⦁	test Block: Independent test cases that are mapped directly to JUnit 5 test methods

```
test Login {
    POST "/api/login" {
        body = "{ \"username\": \"$user\", \"password\": \"1234\" }";
    }
    expect status = 200;
    expect header "Content-Type" contains "json";
    expect body contains "\"token\":";
}
```
Each test block can include:

⦁	One or more HTTP requests (GET, POST, PUT, DELETE)
⦁	Multiple assertions (expect status, expect header, expect body contains)

#### 3. Implementation Architecture
```
Project Structure
├── ast.h # Abstract Syntax Tree definitions
├── lexer.l # Tokenizer (Flex)
├── parser.y # Grammar, AST builder, and Java code generator (Bison)
├── Makefile # Build automation
├── examples.test # Example DSL input file
└── README.md # This guide
```
**Lexical Analysis (lexer.l)** 

⦁	Built using Flex 
⦁	Recognizes tokens such as test, expect, status, body, let, config, etc. 
⦁	Whitespace and comments (// ...) are ignored. 
⦁	Identifiers, string literals, and numbers are extracted.
 
**Syntax Analysis & Code Generation (parser.y)**

⦁	Built using Bison 
⦁	Validates the token sequence according to grammar rules. 
⦁	Constructs an Abstract Syntax Tree (AST) as defined in ast.h. 
⦁	If parsing succeeds, it generates a Java class named GeneratedTests.java. 
⦁	Each DSL construct maps directly to Java code: 

	config → static setup block (@BeforeAll) 
	test → JUnit test method 
	expect → JUnit assertion statements 

**Abstract Syntax Tree (ast.h).**

⦁	Defines structured nodes: Program, Config, Let, Test, Request, Assertion, etc. 
⦁	Models program structure and performs variable substitution during code generation.

**Makefile**

Provides a complete automation of the compilation process:
```
make       # Builds the parser (testlang)
make clean # Removes all generated files
```

#### 4. Compilation Workflow

**Step 1 — Compile the Parser**

From project root:

```
make
```

This builds the executable testlang.

![Reference Image](/Screenshots/Screenshot%202025-10-26%20090725.png)

**Step 2 — Generate the Java Test File**

Provide a .test file (examples.test) and run:

``
./testlang examples.test
``

![Reference Image](/Screenshots/run%20.png)

And can see ***GenaratedTests.java*** file appear in project structure

![Reference Image](/Screenshots/java%20code.png)

**Step 3 — Run the Tests in IntelliJ / Backend Project**

⦁	Open the Spring Boot backend project (e.g., it23614062_backend).
⦁	Copy GeneratedTests.java to
```
dsrc/test/java/com/example/demo/
```
⦁	Run the backend (demo).
⦁	Right-click GeneratedTests → Run 'GeneratedTests'.


The generated test suite was executed in IntelliJ IDEA using a running Spring Boot (Java 21) backend.
All test cases (Login, GetUser, UpdateUser, DeleteUser) executed successfully.

![Reference Image](/Screenshots/backend.png)


#### 6. Error Handling 

The parser provides clear diagnostic messages to help identify incorrect syntax or type errors.

| Scenario            | Example                         | Output                                   |
| ------------------- | ------------------------------- | ---------------------------------------- |
| Invalid Identifier  | `let 2a = "x";`                 | `Line 1: expected IDENT after 'let'`     |
| Invalid Body Type   | `POST "/x" { body = 123; };`    | `Line N: expected STRING after 'body ='` |
| Invalid Status Type | `expect status = "200";`        | `Line N: expected NUMBER for status`     |
| Missing Semicolon   | `GET "/x" expect status = 200;` | `Line N: expected ';' after request`     |

#### Invalid Identifier

Use following test case and run 

![Reference Image](/Screenshots/Invalid%20identifier.png)

error message 

![Reference Image](/Screenshots/invalid%20identifier%20error%20message.png)

#### Invalid Body Type 

Use following test case and run

![Reference Image](/Screenshots/Invalid%20Body.png)

error message 

![Reference Image](/Screenshots/Invalid%20Body%20error%20message.png)

#### Invalid Status Type 

Use following test case and run

![Reference Image](/Screenshots/Invalid%20status%20type%20.png)

error message 

![Reference Image](/Screenshots/Invalid%20status%20type%20error%20message.png)

#### Missing Semicolon

Use following test case and run

![Reference Image](/Screenshots/Missing%20semicolen.png)

error message 

![Reference Image](/Screenshots/Missing%20semicolen%20error%20message.png)


#### Command Summary

| Task            | Command                                                                                   |
| --------------- | ----------------------------------------------------------------------------------------- |
| Build parser    | `make`                                                                                    |
| Run parser      | `./testlang examples.test`                                                                   
| Clean build     | `make clean`                                                                              |
