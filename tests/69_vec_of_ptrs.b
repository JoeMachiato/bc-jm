main() {
    auto a, b, c;
    auto ptrs[3];
    a = 10;
    b = 20;
    c = 30;
    ptrs[0] = &a;
    ptrs[1] = &b;
    ptrs[2] = &c;
    return(*ptrs[0] + *ptrs[1] + *ptrs[2]);
}
