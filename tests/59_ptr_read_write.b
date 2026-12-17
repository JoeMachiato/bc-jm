main() {
    auto x, p, r;
    x = 10;
    p = &x;
    r = *p;
    *p = 25;
    return(r + x + *p);
}
