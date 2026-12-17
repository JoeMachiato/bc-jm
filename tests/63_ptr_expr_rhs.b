main() {
    auto a, b, z, pa, pb;
    a = 6;
    b = 4;
    z = 0;
    pa = &a;
    pb = &b;
    return(*pa * *pb + -*pb + !*(&z) + *(pa));
}
