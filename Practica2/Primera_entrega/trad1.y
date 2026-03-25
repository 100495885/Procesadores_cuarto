// Equipo: [Nombre del equipo y nombres],correo@mail.com
// Translator from C to Lisp prefix notation - Practice Final Part 1

%{                          // SECCION 1 Declaraciones de C-Yacc

#include <stdio.h>
#include <ctype.h>            // declaraciones para tolower
#include <string.h>           // declaraciones para cadenas
#include <stdlib.h>           // declaraciones para exit ()

#define FF fflush(stdout);    // para forzar la impresion inmediata

int yylex () ;
int yyerror () ;
char *mi_malloc (int) ;
char *gen_code (char *) ;
char *int_to_string (int) ;
char *char_to_string (char) ;

char temp [2048] ;

// Abstract Syntax Tree (AST) Node Structure

typedef struct ASTnode t_node ;

struct ASTnode {
    char *op ;
    int type ;		// leaf, unary or binary nodes
    t_node *left ;
    t_node *right ;
} ;


// Definitions for explicit attributes

typedef struct s_attr {
    int value ;    // - Numeric value of a NUMBER 
    char *code ;   // - to pass IDENTIFIER names, and other translations 
    t_node *node ; // - for possible future use of AST
} t_attr ;

#define YYSTYPE t_attr

%}

// Definitions for explicit attributes

%token NUMBER        
%token IDENTIF       // Identificador=variable
%token INTEGER       // identifica el tipo entero
%token STRING
%token MAIN          // identifica el comienzo del proc. main
%token WHILE         // identifica el bucle while
%token PUTS          // funcion puts para imprimir strings
%token PRINTF        // funcion printf para imprimir

%token AND           // operador &&
%token OR            // operador ||
%token NOT           // operador !
%token EQ            // operador ==
%token NEQ           // operador !=
%token LE            // operador <=
%token GE            // operador >=
%token MOD           // operador %



%right '='                    // es la ultima operacion que se debe realizar
%left OR                      // operador ||
%left AND                     // operador &&
%left EQ NEQ '<' '>' LE GE   // operadores de comparacion
%left '+' '-'                 // menor orden de precedencia
%left '*' '/' MOD             // orden de precedencia intermedio
%left UNARY_SIGN              // mayor orden de precedencia
%right NOT                    // negacion logica

%%                            // Seccion 3 Gramatica - Semantico

// programa = declaraciones + funciones
programa:                 { ; }
            | programa declaracion_variables  { ; }
            | programa funcion                { ; }
            ;

// Declaraciones de variables globales
declaracion_variables:
        INTEGER lista_variables ';'   { ; }
        ;

lista_variables:
        IDENTIF                       { sprintf (temp, "(setq %s 0)", $1.code) ;
                                        printf ("%s\n", temp) ; }
        | IDENTIF '=' NUMBER          { sprintf (temp, "(setq %s %d)", $1.code, $3.value) ;
                                        printf ("%s\n", temp) ; }
        | lista_variables ',' IDENTIF { sprintf (temp, "(setq %s 0)", $3.code) ;
                                        printf ("%s\n", temp) ; }
        | lista_variables ',' IDENTIF '=' NUMBER { sprintf (temp, "(setq %s %d)", $3.code, $5.value) ;
                                                    printf ("%s\n", temp) ; }
        ;

// Definicion de funcion main
funcion:
        MAIN '(' ')' '{' bloque '}'   { sprintf (temp, "(defun main ()") ;
                                        printf ("%s\n", temp) ;
                                        printf (")\n(main)\n") ; }
        ;

// Bloque de sentencias
bloque:                               { ; }
        | bloque sentencia            { ; }
        ;

// Sentencias
sentencia:
        IDENTIF '=' expresion ';'     { sprintf (temp, "  (setq %s %s)", $1.code, $3.code) ;
                                        printf ("%s\n", temp) ; }
        | PUTS '(' STRING ')' ';'     { sprintf (temp, "  (print %s)", $3.code) ;
                                        printf ("%s\n", temp) ; }
        | PRINTF '(' STRING parametros_printf ')' ';' { ; }
        | WHILE '(' expresion ')' '{' bloque '}' { sprintf (temp, "  (loop while %s do", $3.code) ;
                                                    printf ("%s\n", temp) ;
                                                    printf ("  )\n") ; }
        ;

// Parametros de printf
parametros_printf:
        elementos
        ;

elementos:
        ',' elemento
        | elementos ',' elemento
        ;

// Elemento para printf (puede ser expresion o string)
elemento:
        termo_simple                  { sprintf (temp, "(princ %s)", $1.code) ;
                                        printf ("%s\n", temp) ; }
        ;

// Termino simple sin ambigüedades
termo_simple:
        IDENTIF                       { $$.code = $1.code ; }
        | NUMBER                      { sprintf (temp, "%d", $1.value) ;
                                        $$.code = gen_code (temp) ; }
        | STRING                      { $$.code = $1.code ; }
        ;

// Expresiones con operadores logicos y de comparacion
expresion:
        termino                       { $$ = $1 ; }
        | expresion '+' expresion     { sprintf (temp, "(+ %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion '-' expresion     { sprintf (temp, "(- %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion '*' expresion     { sprintf (temp, "(* %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion '/' expresion     { sprintf (temp, "(/ %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion MOD expresion     { sprintf (temp, "(mod %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion AND expresion     { sprintf (temp, "(and %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion OR expresion      { sprintf (temp, "(or %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion EQ expresion      { sprintf (temp, "(= %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion NEQ expresion     { sprintf (temp, "(/= %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion '<' expresion     { sprintf (temp, "(< %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion LE expresion      { sprintf (temp, "(<= %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion '>' expresion     { sprintf (temp, "(> %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | expresion GE expresion      { sprintf (temp, "(>= %s %s)", $1.code, $3.code) ;
                                        $$.code = gen_code (temp) ; }
        | NOT expresion               { sprintf (temp, "(not %s)", $2.code) ;
                                        $$.code = gen_code (temp) ; }
        ;

termino:
        operando                      { $$ = $1 ; }                          
        |   '+' operando %prec UNARY_SIGN      { $$ = $2 ; }
        |   '-' operando %prec UNARY_SIGN      { sprintf (temp, "(- %s)", $2.code) ;
                                                 $$.code = gen_code (temp) ; }    
        ;

operando:
        IDENTIF                       { sprintf (temp, "%s", $1.code) ;
                                        $$.code = gen_code (temp) ; }
        | NUMBER                      { sprintf (temp, "%d", $1.value) ;
                                        $$.code = gen_code (temp) ; }
        | STRING                      { $$ = $1 ; }
        | '(' expresion ')'           { $$ = $2 ; }
        ;


%%                            // SECCION 4    Codigo en C

int n_line = 1 ;

int yyerror (mensaje)
char *mensaje ;
{
    fprintf (stderr, "%s en la linea %d\n", mensaje, n_line) ;
    printf ( "\n") ;	// bye
}

char *int_to_string (int n)
{
    char ltemp [2048] ;

    sprintf (ltemp, "%d", n) ;

    return gen_code (ltemp) ;
}

char *char_to_string (char c)
{
    char ltemp [2048] ;

    sprintf (ltemp, "%c", c) ;

    return gen_code (ltemp) ;
}

char *my_malloc (int nbytes)       // reserva n bytes de memoria dinamica
{
    char *p ;
    static long int nb = 0;        // sirven para contabilizar la memoria
    static int nv = 0 ;            // solicitada en total

    p = malloc (nbytes) ;
    if (p == NULL) {
        fprintf (stderr, "No queda memoria para %d bytes mas\n", nbytes) ;
        fprintf (stderr, "Reservados %ld bytes en %d llamadas\n", nb, nv) ;
        exit (0) ;
    }
    nb += (long) nbytes ;
    nv++ ;

    return p ;
}


/***************************************************************************/
/********************** Seccion de Palabras Reservadas *********************/
/***************************************************************************/

typedef struct s_keyword { // para las palabras reservadas de C
    char *name ;
    int token ;
} t_keyword ;

t_keyword keywords [] = { // define las palabras reservadas y los
    "main",        MAIN,           // y los token asociados
    "int",         INTEGER,
    "puts",        PUTS,
    "printf",      PRINTF,
    "while",       WHILE,
    "&&",          AND,
    "||",          OR,
    "!",           NOT,
    "==",          EQ,
    "!=",          NEQ,
    "<=",          LE,
    ">=",          GE,
    "%",           MOD,
    NULL,          0               // para marcar el fin de la tabla
} ;

t_keyword *search_keyword (char *symbol_name)
{                                  // Busca n_s en la tabla de pal. res.
                                   // y devuelve puntero a registro (simbolo)
    int i ;
    t_keyword *sim ;

    i = 0 ;
    sim = keywords ;
    while (sim [i].name != NULL) {
	    if (strcmp (sim [i].name, symbol_name) == 0) {
		                             // strcmp(a, b) devuelve == 0 si a==b
            return &(sim [i]) ;
        }
        i++ ;
    }

    return NULL ;
}

 
/***************************************************************************/
/******************* Seccion del Analizador Lexicografico ******************/
/***************************************************************************/

char *gen_code (char *name)     // copia el argumento a un
{                                      // string en memoria dinamica
    char *p ;
    int l ;
	
    l = strlen (name)+1 ;
    p = (char *) my_malloc (l) ;
    strcpy (p, name) ;
	
    return p ;
}


int yylex ()
{
// NO MODIFICAR ESTA FUNCION SIN PERMISO
    int i ;
    unsigned char c ;
    unsigned char cc ;
    char ops_expandibles [] = "!<=|>%&/+-*" ;
    char temp_str [256] ;
    t_keyword *symbol ;

    do {
        c = getchar () ;

        if (c == '#') {	// Ignora las lineas que empiezan por #  (#define, #include)
            do {		//	OJO que puede funcionar mal si una linea contiene #
                c = getchar () ;
            } while (c != '\n') ;
        }

        if (c == '/') {	// Si la linea contiene un / puede ser inicio de comentario
            cc = getchar () ;
            if (cc != '/') {   // Si el siguiente char es /  es un comentario, pero...
                ungetc (cc, stdin) ;
            } else {
                c = getchar () ;	// ...
                if (c == '@') {	// Si es la secuencia //@  ==> transcribimos la linea
                    do {		// Se trata de codigo inline (Codigo embebido en C)
                        c = getchar () ;
                        putchar (c) ;
                    } while (c != '\n') ;
                } else {		// ==> comentario, ignorar la linea
                    while (c != '\n') {
                        c = getchar () ;
                    }
                }
            }
        } else if (c == '\\') c = getchar () ;
		
        if (c == '\n')
            n_line++ ;

    } while (c == ' ' || c == '\n' || c == 10 || c == 13 || c == '\t') ;

    if (c == '\"') {
        i = 0 ;
        do {
            c = getchar () ;
            temp_str [i++] = c ;
        } while (c != '\"' && i < 255) ;
        if (i == 256) {
            printf ("AVISO: string con mas de 255 caracteres en linea %d\n", n_line) ;
        }		 	// habria que leer hasta el siguiente " , pero, y si falta?
        temp_str [--i] = '\0' ;
        yylval.code = gen_code (temp_str) ;
        return (STRING) ;
    }

    if (c == '.' || (c >= '0' && c <= '9')) {
        ungetc (c, stdin) ;
        scanf ("%d", &yylval.value) ;
//         printf ("\nDEV: NUMBER %d\n", yylval.value) ;        // PARA DEPURAR
        return NUMBER ;
    }

    if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')) {
        i = 0 ;
        while (((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
            (c >= '0' && c <= '9') || c == '_') && i < 255) {
            temp_str [i++] = tolower (c) ;
            c = getchar () ;
        }
        temp_str [i] = '\0' ;
        ungetc (c, stdin) ;

        yylval.code = gen_code (temp_str) ;
        symbol = search_keyword (yylval.code) ;
        if (symbol == NULL) {    // no es palabra reservada -> identificador antes vrariabre
//               printf ("\nDEV: IDENTIF %s\n", yylval.code) ;    // PARA DEPURAR
            return (IDENTIF) ;
        } else {
//               printf ("\nDEV: OTRO %s\n", yylval.code) ;       // PARA DEPURAR
            return (symbol->token) ;
        }
    }

    if (strchr (ops_expandibles, c) != NULL) { // busca c en ops_expandibles
        cc = getchar () ;
        sprintf (temp_str, "%c%c", (char) c, (char) cc) ;
        symbol = search_keyword (temp_str) ;
        if (symbol == NULL) {
            ungetc (cc, stdin) ;
            yylval.code = NULL ;
            return (c) ;
        } else {
            yylval.code = gen_code (temp_str) ; // aunque no se use
            return (symbol->token) ;
        }
    }

//    printf ("\nDEV: LITERAL %d #%c#\n", (int) c, c) ;      // PARA DEPURAR
    if (c == EOF || c == 255 || c == 26) {
//         printf ("tEOF ") ;                                // PARA DEPURAR
        return (0) ;
    }

    return c ;
}


int main ()
{
    yyparse () ;
}
