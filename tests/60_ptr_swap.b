swap(p, q) {
    auto tmp;
    tmp = *p;
    *p = *q;
    *q = tmp;
}

main() {
    auto a, b;
    a = 3;
    b = 11;
    swap(&a, &b);
    return(a * 10 + b);
}
