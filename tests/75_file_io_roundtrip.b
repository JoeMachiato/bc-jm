main() {
    extrn fopen, fprintf, fclose, fseek;
    extrn ftell, fread, remove, malloc;
    extrn free, b_char, b_lchar;
    auto f, size, n, buf;
    auto i, c, lines, num, total;

    f = fopen("tmp_test_75.txt", "wb");
    if (f == 0) return(1);
    fprintf(f, "alpha %d*n", 12);
    fprintf(f, "beta %d*n", 34);
    fprintf(f, "gamma %d*n", 56);
    fclose(f);

    f = fopen("tmp_test_75.txt", "rb");
    if (f == 0) return(2);
    fseek(f, 0, 2);
    size = ftell(f);
    fseek(f, 0, 0);

    buf = malloc(size + 1);
    if (buf == 0) return(3);
    n = fread(buf, 1, size, f);
    b_lchar(buf, n, 0);
    fclose(f);
    remove("tmp_test_75.txt");

    if (size != 26) return(4);
    if (n != 26) return(5);

    i = 0;
    lines = 0;
    total = 0;
    while (b_char(buf, i) != 0) {
        c = b_char(buf, i);
        if (c == '*n') {
            lines = lines + 1;
            i = i + 1;
        }
        else if (c >= '0' & c <= '9') {
            num = 0;
            while (b_char(buf, i) >= '0' & b_char(buf, i) <= '9') {
                num = num * 10 + (b_char(buf, i) - '0');
                i = i + 1;
            }
            total = total + num;
        }
        else {
            i = i + 1;
        }
    }

    free(buf);
    if (lines != 3) return(6);

    return(total + lines + size);
}
