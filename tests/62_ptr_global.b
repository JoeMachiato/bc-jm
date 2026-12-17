g 12;

inc(p, delta) {
    *p = *p + delta;
}

main() {
    extrn g;
    auto p;
    p = &g;
    *p = *p + 5;
    inc(&g, 8);
    return(g + *p);
}
