compute(x, y) {
    auto a, b;
    auto c;
    a = x + y;
    b = x * y;
    c = a + b;
    return(c - x);
}

main() {
    return(compute(4, 5));
}
