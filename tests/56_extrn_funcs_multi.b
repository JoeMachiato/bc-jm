main() {
    extrn printf, strlen, malloc, free;
    auto p, a, b;
    p = malloc(16);
    a = strlen("hello");
    b = printf("ok*n");
    if (p != 0) {
        a = a + 1;
    }
    free(p);
    return(a + b);
}
