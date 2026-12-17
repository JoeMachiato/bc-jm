main() {
    auto v[4];
    auto p;
    v[0] = 5;
    v[1] = 10;
    v[2] = 15;
    v[3] = 20;
    p = &v[2];
    *p = *p + 30;
    return(v[2] + *(&v[1]));
}
