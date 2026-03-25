# Procesadores del Lenguaje — Curso 2025-2026

## Práctica Final — Primera Parte
### Traductor de un subconjunto de C a un lenguaje en notación prefija (Lisp)

> Conversión a Markdown del PDF original. He estructurado y normalizado el contenido para que sea más fácil de consumir por un agente. En los fragmentos de código he revisado visualmente lo principal, pero si vas a reutilizar una línea de código crítica conviene contrastarla con el PDF original.

---

## 1. Objetivo de la práctica

Esta primera parte de la práctica consiste en **aumentar el traductor de la sesión previa (`calc7`)**.

Se seguirá con el esquema de traducción que permite **propagar hacia arriba en la gramática** las traducciones que se van realizando. Ahora se ampliará la gramática para permitir la **traducción de fragmentos de código C**.

La salida seguirá siendo en **notación prefija**, correspondiente a una variante del lenguaje **Lisp**.

---

## 2. Trabajo a realizar

Se pide la **traducción de sentencias de un subconjunto del lenguaje C a notación prefija**, para que posteriormente sean evaluadas por un intérprete de Lisp.

### Instrucciones

1. Leed el enunciado completo antes de comenzar.
2. Descargad el código `trad1e.y` y renombradlo a `trad1.y`. Estudiad el código proporcionado y explicado en las páginas siguientes:
   - El resumen de cambios de la próxima página.
   - La estructura de pila y sus atributos.
   - Los nuevos tokens.
   - Las funciones de código C disponibles y comentadas más adelante.
   - La gramática que soluciona la aproximación previa.
3. Desarrollad los puntos indicados en las **Especificaciones** hasta donde os dé tiempo.
   - En futuras sesiones se continuará con ellas.
4. Podéis evaluar los resultados de traducción usando el intérprete online:
   - `https://rextester.com/l/common_lisp_online_compiler`

### Forma de probarlo

- Editar un fichero, por ejemplo `prueba.txt`, con una serie de sentencias.
- Ejecutar:

```bash
cat prueba.txt | ./trad1
```

- Copiar la salida y pegarla en la ventana del intérprete.
- Con `F8` se compila y ejecuta.

---

## 3. Entrega

Subid el fichero `trad1.y` con el trabajo realizado hasta el momento.

Incluid en la cabecera del fichero **dos líneas de comentario iniciales**:

1. La primera con vuestro número de equipo y vuestros nombres separados por comas.
2. La segunda con los correos electrónicos, separados con una coma.

Además, entregad también un documento llamado `trad1.pdf` con una **breve explicación del trabajo realizado**.

Antes y después de hacer la entrega, comprobad que:

- funciona correctamente,
- cumple con las indicaciones.

---

## 4. Pasos de integración / Resumen de cambios

- Se han eliminado las directivas `%type` para asegurar el uso de **atributos explícitos**.
  - No se recomienda usar la versión implícita salvo que tengáis soltura depurando errores.
  - En los exámenes se pedirá usar la forma explícita.

- Se sustituye la estructura `%union` por un `struct`.

- Los atributos de la estructura se renombran como:
  - `valor` -> `value`
  - `cadena` -> `code`
  - Se añade `node` para posible uso de AST en el futuro.

- Se ha cambiado el token `VARIABLE` por `IDENTIF`.
  - A partir de ahora los nombres de variables podrán servir también como nombre de vectores y funciones.
  - Se pasa de usar el atributo `indice` (`%c`) a `code` (`%s`).

- Se han añadido nuevos tokens.

- Se añaden estructuras y funciones para gestionar los **AST binarios**.

- Se renombran funciones de C y variables a su versión en inglés:
  - `genera_cadena` -> `gen_code`
  - `busca_palabra_reservada` -> `search_keyword`
  - etc.

- Se ha incorporado la gramática de la **segunda aproximación**, usando **código diferido**.

- `yylex` ya no proporciona saltos de línea `\n`; se sustituyen por `;` para marcar el fin de cada sentencia.

---

## 5. Código auxiliar propuesto para la Práctica Final

Se proporciona un código de partida para resolver diversos aspectos relacionados con la práctica. Es importante entender su funcionamiento.

Se proporcionan las estructuras de datos y primitivas necesarias, en concreto las relacionadas con:

- las palabras reservadas,
- el analizador lexicográfico dedicado.

El bloque inicial de `yylex` realiza diversas funciones relacionadas con separadores y comentarios.

### 5.1. Bloque inicial de `yylex`

```c
int yylex ()
{
    int i ;
    unsigned char c ;
    unsigned char cc ;
    char expandable_ops [] = "!<=>|%/&+-*" ;
    char temp_str [256] ;
    t_keyword *symbol ;

    do {
        c = getchar () ;

        if (c == '#') {
            // Ignora las líneas que empiezan por # (#define, #include)
            do {
                // OJO que puede funcionar mal si una línea contiene #
                c = getchar () ;
            } while (c != '\n') ;
        }

        if (c == '/') { // Si la línea contiene un / posible inicio de comentario
            cc = getchar () ;
            if (cc != '/') { // Si el siguiente char es /
                // => es un comentario, pero...
                ungetc (cc, stdin) ;
            } else {
                c = getchar () ;
                if (c == '@') { // Si es la secuencia //@ ==> la transcribimos
                    do { // Se trata de código inline (código embebido en C)
                        c = getchar () ;
                        putchar (c) ;
                    } while (c != '\n') ;
                } else { // ==> comentario, ignorar la línea
                    while (c != '\n') {
                        c = getchar () ;
                    }
                }
            }
        }

        if (c == '\n')
            n_line++ ;

    } while (c == ' ' || c == '\n' || c == 10 || c == 13 || c == '\t') ;

    ...
}
```

---

## 6. Tratamiento de separadores, strings y números en `yylex`

### 6.1. Separadores

Antes se consideraba separador solo el espacio en blanco. Ahora también se incluyen:

- tabuladores,
- saltos de línea `\n`,
- retornos de carro `\r`.

Ya no interesa terminar una expresión con `<intro>`, sino separar una sentencia del lenguaje de otra. Se hará usando el carácter `;`, correctamente identificado como literal en la gramática del parser.

```c
int yylex ()
{
    do {
        ...
    } while ((c == ' ' || c == '\n' || c == 10 || c == 13 || c == '\t')) ;
    ...
}
```

### 6.2. Cadenas literales (`STRING`)

Cuando se detecta `"`, el scanner recopila la secuencia hasta encontrar otra `"`.
La cadena se almacena en `temp_str` y se devuelve como token `STRING`.

Útil para funciones como `printf` y `puts`.

```c
if (c == '"') {
    i = 0 ;
    do {
        c = getchar () ;
        temp_str [i++] = c ;
    } while (c != '"' && i < 255) ;

    if (i == 256) {
        printf ("WARNING: string with more than 255 characters in line %d\n",
                n_line) ;
    }

    temp_str [--i] = '\0' ;
    yylval.code = gen_code (temp_str) ;
    return (STRING) ;
}
```

### 6.3. Números (`NUMBER`)

Aunque se detecte un punto decimal, se tratarán como números enteros.

```c
if (c == '.' || (c >= '0' && c <= '9')) {
    ungetc (c, stdin) ;
    scanf ("%d", &yylval.value) ;
    return NUMBER ;
}
```

---

## 7. Palabras reservadas e identificadores

Se asume que las **palabras reservadas** son todas aquellas que no se pueden usar para definir nuevas variables y funciones, porque ya están definidas por el lenguaje.

En C podrían ser, por ejemplo:

- `if`
- `then`
- `else`
- `for`
- `while`
- etc.

También se pueden incluir:

- `main`
- `printf`
- `puts`
- operadores compuestos como `<=`

El procedimiento consiste en disponer de una **tabla** que relacione cada palabra reservada con su token del parser.

### 7.1. Lectura de identificadores

```c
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

    if (symbol == NULL) {
        // no es palabra reservada -> identificador
        return (IDENTIF) ;
    } else {
        return (symbol->token) ;
    }
}
```

### Ideas clave

- Si una secuencia empieza por un carácter alfabético, se recopila mientras los siguientes sean alfanuméricos o `_`.
- Todos los caracteres alfabéticos se convierten a minúscula con `tolower`.
- La secuencia resultante se compara con la tabla mediante `search_keyword`.
- Si no aparece en la tabla, se devuelve `IDENTIF`.
- Antes se copia a memoria dinámica mediante `gen_code` para asignarla a `yylval.code`.

---

## 8. Operadores compuestos como palabras reservadas

Un caso especial son los operadores lógicos compuestos, como:

- `==`
- `&&`

Se tratarán como palabras reservadas.

Cuando se detecta el inicio posible de uno de estos operadores, se combina con el siguiente símbolo para comprobar si el conjunto está definido como palabra reservada.

Si no lo está, se devuelve el segundo carácter a la entrada y se retorna el primero como literal.

```c
char expandable_ops [] = "!<=>|%/&+-*" ;
...
if (strchr (expandable_ops, c) != NULL) { // busca c en operadores expandibles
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
```

### Devolución por defecto como literal

Si nada anterior aplica, se devuelve el carácter como literal, salvo fin de fichero.

```c
if (c == EOF || c == 255 || c == 26) {
    return (0) ;
}

return c ;
```

---

## 9. Tabla de palabras reservadas y función `search_keyword`

Se muestran ahora las definiciones relacionadas con las palabras reservadas.

En la tabla `keywords` se asocia cada palabra reservada con su token correspondiente.

```c
typedef struct s_keyword { // para las palabras reservadas de C
    char *name ;
    int token ;
} t_keyword ;

t_keyword keywords [] = { // define las palabras reservadas
    "main", MAIN,       // y los token asociados
    "int",  INTEGER,
    NULL,   0            // para marcar el fin de la tabla
} ;

t_keyword *search_keyword (char *symbol_name)
{
    // Busca symbol_name en la tabla de palabras reservadas
    // y devuelve puntero a registro (símbolo)

    int i ;
    t_keyword *sim ;

    i = 0 ;
    sim = keywords ;
    while (sim[i].name != NULL) {
        if (strcmp (sim[i].name, symbol_name) == 0) {
            // strcmp(a, b) devuelve == 0 si a == b
            return &(sim[i]) ;
        }
        i++ ;
    }

    return NULL ;
}
```

La función `search_keyword` devuelve:

- un puntero al registro de la tabla si encuentra la palabra,
- `NULL` en caso contrario.

Inicialmente se definen dos palabras reservadas:

- `int`
- `main`

---

## 10. Gestión básica de memoria dinámica

Otras funciones conocidas que se reutilizan son `my_malloc` y `gen_code`.

### 10.1. `my_malloc`

```c
char *my_malloc (int nbytes)      // reserva n bytes de memoria dinámica
{
    char *p ;
    static long int nb = 0 ;      // sirven para contabilizar la memoria
    static int nv = 0 ;           // solicitada en total

    p = malloc (nbytes) ;
    if (p == NULL) {
        fprintf (stderr, "No memoria left for additional %d bytes\n", nbytes) ;
        fprintf (stderr, "%ld bytes reserved in %d calls\n", nb, nv) ;
        exit (0) ;
    }

    nb += (long) nbytes ;
    nv++ ;

    return p ;
}
```

### 10.2. `gen_code`

```c
char *gen_code (char *name)       // copia el argumento a un
{                                 // string en memoria dinámica
    char *p ;
    int l ;

    l = strlen (name) + 1 ;
    p = (char *) my_malloc (l) ;
    strcpy (p, name) ;

    return p ;
}
```

Ambas existen ya como `malloc` y `strdup`, pero se redefinen aquí para que se entienda su funcionamiento y para añadir alguna funcionalidad.

---

## 11. Cabeceras, prototipos y variable temporal global

En la primera sección del parser se añaden cabeceras para declarar funciones necesarias para:

- comparación y copia de cadenas (`string.h`),
- conversión a minúsculas (`ctype.h`),
- salida del programa (`stdlib.h`),
- entrada/salida estándar (`stdio.h`).

También se incluye una sección de prototipos y una variable global temporal `temp` para generar secuencias de traducción.

```c
%{                      // SECCION 1 Declaraciones de C-Yacc

#include <stdio.h>
#include <ctype.h>      // declaraciones para tolower
#include <string.h>     // declaraciones para strings
#include <stdlib.h>     // declaraciones para exit ()

#define FF fflush(stdout);   // para forzar la impresión inmediata

int yylex () ;
void yyerror () ;
char *my_malloc (int) ;
char *gen_code (char *) ;

char temp [2048] ;
```

---

## 12. Tipo de la pila del parser y tokens

Como ya no hace falta evaluar variables de un solo carácter, el tipo `index` deja de ser útil.

Se sustituye por el atributo `code` de tipo `char*`, que contendrá:

- el nombre de cada variable,
- las traducciones durante el análisis sintáctico.

El atributo `value` se utilizará para almacenar valores numéricos.

También se declaran varios tokens nuevos.

### 12.1. Versión con atributos explícitos

```c
// Definitions for explicit attributes

typedef struct s_attr {
    int value ;
    char *code ;
    t_node *node ;   // for possible future use of AST
} t_attr ;

#define YYSTYPE t_attr
%}

// Definitions for explicit attributes

%token NUMBER
%token IDENTIF    // Identificador=variable
%token INTEGER    // identifica el tipo entero
%token STRING
%token MAIN       // identifica el comienzo del proc. main
%token WHILE      // identifica el bucle while
```

### 12.2. Versión antigua con atributos implícitos

```c
// Definitions for implicit attributes.
// USE THESE ONLY AT YOUR OWN RISK

/*
%union {
    int value ;     // valor numérico de un NUMERO
    char *code ;    // para pasar los nombres de IDENTIFES
}

%token <value> NUMBER
%token <code> IDENTIF
%token <code> INTEGER
%token <code> STRING
%token <code> MAIN
%token <code> WHILE

%type <...> Axiom ...
*/
```

### Motivos del cambio

- Los atributos implícitos provocan algunos errores difíciles de depurar.
- La estructura `struct` facilita trabajar con atributos explícitos simultáneos.

---

## 13. Especificaciones (Frontend)

Las especificaciones previas del fichero `trad1e.y` proporcionado son:

- Hay una estructura jerárquica en la gramática que empieza con:
  - **Axioma**, encargado de la recursividad (`r_axioma`) y deriva a:
  - **Sentencia**, que a su vez deriva a asignaciones e impresión de expresiones.

- La sentencia que contiene únicamente una expresión se ha eliminado.
  - Aunque en C se permiten sentencias como `1+23;`, no se les sacará partido.
  - Además pueden ser fuente de conflictos.

- Podéis añadir vuestra solución para asignaciones encadenadas si disponéis de ella.

- El código de `trad1e.y` utiliza **código diferido**.
  - El posible uso de AST se deja para más adelante.

- Estudiad las soluciones proporcionadas para:
  - `termino ::= operando`
  - `termino ::= + operando`
  - `termino ::= - operando`
  - `operando ::= IDENTIF`
  - `operando ::= ( expresion )`

Se propone una secuencia de pasos para desarrollar la práctica. Se recomienda abordar cada paso de forma secuencial.

---

## 14. Paso 1: Variables globales

Incluid la definición de variables globales en la gramática.

### 14.1. Declaración simple

En C:

```c
int <id> ;
```

Debe traducirse a:

```lisp
(setq <id> 0)
```

En Lisp hay que incluir un segundo parámetro para inicializar las variables. En la forma más simple, el valor será `0` por omisión.

Puede haber **0, 1 o más líneas** con definiciones de variables, cada una comenzando por `int`.

### 14.2. Declaración con inicialización

En C:

```c
int <id> = <cte> ;
```

Debe traducirse a:

```lisp
(setq <id> <cte>)
```

Aquí `<cte>` representa un valor numérico constante. Por ahora **no** se consideran expresiones en las declaraciones.

### 14.3. Declaración múltiple con inicializaciones opcionales

En C:

```c
int <id1> = 3, <id2>, ..., <idk> = 1 ;
```

Debe traducirse a una secuencia de definiciones individuales:

```lisp
(setq <id1> 3)
(setq <id2> 0)
...
(setq <idk> 1)
```

El orden de impresión de las variables debe corresponder al de la declaración.

### Observación importante

Se asignan **valores constantes numéricos**, no expresiones evaluables. Esto es así porque para variables globales en C no es posible evaluar esas expresiones en tiempo de ejecución en el momento de compilación.

Algunos compiladores sí son capaces de evaluar expresiones simples como:

```c
int ab32 = 3 + 7 ;
```

y sustituirlas por:

```c
int ab32 = 10 ;
```

pero sigue siendo una tarea realizada en **tiempo de compilación**.

> A partir de este punto comenzamos a traducir de C a Lisp.

---

## 15. Paso 2: Función `main`

En C, `main` es el procedimiento/función principal.

Debe tener una palabra reservada en la tabla correspondiente y enlazar con el token `MAIN`.

Hay que ampliar la gramática para reconocer la función `main`, permitiendo la inclusión de sentencias.

### Ejemplo de traducción

#### Entrada C

```c
int a ;
main () {
    a = a + 1 ;
}
//@ (main)
```

#### Salida Lisp

```lisp
(setq a 0)
(defun main ()
  (setq a (+ a 1))
)
(main)
```

> El comentario `//@ (main)` sirve para ejecutar el programa.

### Restricción estructural sugerida

La estructura del programa en C debe ser:

```text
<Decl Variables> <Def Funciones>
```

En teoría podría intercalarse ambos tipos de definiciones, pero eso puede producir conflictos en el parser. Por ello se recomienda una estructura fija.

Las sentencias definidas por la gramática **solo deben aparecer dentro del cuerpo de una función**.

### Recomendaciones de diseño de la gramática

1. Diseñar una gramática lo más jerárquica y estructurada posible.
   - Los nombres de los no terminales deben ser significativos.
2. Esto evita errores típicos de diseños enmarañados o excesivamente complicados.
3. Se sugiere usar una estructura que empiece con declaración de variables y continúe con definición de funciones.
4. Se recomienda definir las funciones en **orden inverso de jerarquía**:
   - primero las funciones más sencillas,
   - después la principal (`main`).

Esto permitirá que más adelante el traductor tenga referencia de las funciones usadas porque ya se han definido previamente.

En C, cuando una función se usa antes de haberse definido, suele requerirse una **declaración previa o prototipo**. En Lisp, las funciones deben definirse antes de ser usadas. Para evitar complicaciones con prototipos, se usarán programas en C con funciones en orden jerárquico inverso.

---

## 16. Paso 3: Impresión de cadenas

Para imprimir cadenas literales se propone:

```c
puts(<string>);
```

que se convierte en:

```lisp
(print <string>)
```

### Ejemplo

```c
puts("Hola mundo");
```

se convierte en:

```lisp
(print "Hola mundo")
```

Comprobad que `yylex` detecta las secuencias entre dobles comillas y las envía como un token `STRING`.

---

## 17. Paso 4: Impresión de expresiones y cadenas con `printf`

Sustituid la sentencia para imprimir usando `@` por una nueva que comience con la palabra reservada `printf`.

El formato de la impresión será:

```c
printf(<string>, <elem1>, ..., <elemN>);
```

### 17.1. Caso simplificado

Empezad por la versión:

```c
printf(<string>, <elem1>);
```

traduciéndola a:

```lisp
(princ <elem1>)
```

#### Nota importante

La primera cadena, la cadena de formato, es compleja y requiere un procesamiento mucho más elaborado para interpretarla. Por ahora:

- debe ser reconocida por la gramática,
- pero **no se traducirá de ninguna forma**,
- se omitirá en la traducción.

El segundo parámetro `<elem1>` puede ser:

- una `<expresion>`, o
- un `<string>`

En ambos casos se traducirá como:

```lisp
(princ <elem1>)
```

### 17.2. Caso general

Ampliad la gramática para reconocer:

```c
printf(<string>, <elem1>, ..., <elemN>);
```

Los parámetros `<elemX>` pueden ser una `<expresion>` o un `<string>`.

Deben traducirse preservando el orden original como:

```lisp
(princ <elem1>)...(princ <elemN>)
```

### Diferencia entre `print` y `princ`

- `print` genera un salto de línea al final.
- `princ` omite ese salto y también las dobles comillas de los strings.

---

## 18. Paso 5: Operadores, precedencia y asociatividad

Los operadores aritméticos, lógicos y de comparación en C pueden combinarse sin que el programador aprecie matices particulares.

En realidad son operadores de diferente naturaleza:

- los primeros devuelven valores numéricos,
- los lógicos y de comparación devuelven valores booleanos.

Tendría sentido tratarlos por separado en la gramática, pero debe hacerse con cuidado porque pueden producir:

- conflictos,
- o pérdida de las precedencias definidas por las directivas de Bison.

Los operadores lógicos y de comparación en Lisp se relacionan con los equivalentes en C según la siguiente tabla:

| C    | Lisp |
|------|------|
| `&&` | `and` |
| `||` | `or` |
| `!`  | `not` |
| `!=` | `/=` |
| `==` | `=` |
| `<`  | `<` |
| `<=` | `<=` |
| `>`  | `>` |
| `>=` | `>=` |
| `%`  | `mod` |

Referencia mencionada en el PDF:

- `https://en.cppreference.com/w/c/language/operator_precedence`

> Prestado especial atención a la asociatividad y precedencia definida para cada operador nuevo que incluyáis.

---

## 19. Paso 6: Estructura de control `while`

En C:

```c
while ( <expr> ) { <codigo> }
```

Se traducirá en Lisp como:

```lisp
(loop while <expr> do <codigo>)
```

### Nota importante

Esta sentencia de control en C **no requiere** un separador `;` al final.

El PDF plantea además la cuestión:

```c
while(10-a){ a=a+1 ; }
```

indicando que más adelante se explicará cómo tratar estos casos.

---

## 20. Idea global que transmite el documento

La práctica busca extender un traductor previo para pasar de expresiones simples a un **subconjunto estructurado de C**, con foco en:

- declaraciones globales,
- función `main`,
- impresión con `puts` y `printf`,
- operadores lógicos y de comparación,
- estructura `while`,
- uso de análisis léxico y sintáctico con **Bison/Yacc**,
- y preparación de la infraestructura para posibles AST en el futuro.

