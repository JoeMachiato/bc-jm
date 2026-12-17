main() {
    auto guard1;
    auto v[4];
    auto guard2;
    guard1 = 11;
    guard2 = 13;
    v[0] = 1;
    v[1] = 2;
    v[2] = 3;
    v[3] = 4;
    return(v[0] * 1 + v[1] * 2 + v[2] * 3 + v[3] * 4 + guard1 + guard2);
}
