main() {
    auto v[6];
    auto i;
    i = 0;
    while (i < 6) {
        v[i] = i + 1;
        i = i + 1;
    }
    /* v = [1, 2, 3, 4, 5, 6] */
    v[1 + 2] = v[v[0] + 1] * 10;
    return(v[3] + v[2 * 2 + 1] + v[6 - 6]);
}
