main() {
    auto i;
    auto j;
    auto s;
    i = 0;
    s = 0;
    while(i < 3) {
        j = 0;
        while(j < 4) {
            s = s + 1;
            j = j + 1;
        }
        i = i + 1;
    }
    return(s);
}