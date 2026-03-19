CC=gcc
LEX=flex
YACC=bison -d
testlang: parser.tab.o lex.yy.o
	$(CC) -o $@ $^
parser.tab.c: parser.y ast.h
	$(YACC) parser.y
lex.yy.c: lexer.l parser.tab.h ast.h
	$(LEX) lexer.l
clean:
	rm -f testlang *.o lex.yy.c parser.tab.* GeneratedTests.java