main() {
    extrn b_char, b_lchar, malloc, free, strlen, strcmp;
    auto buf, s, r;
    auto local_buf[2];

    s = "Hello";
    if (b_char(s, 0) != 'H') return(1);
    if (b_char(s, 4) != 'o') return(2);
    if (b_char(s, 5) != 0) return(3);

    buf = malloc(16);
    if (buf == 0) return(4);
    r = b_lchar(buf, 0, 'B');
    if (r != 'B') return(5);
    b_lchar(buf, 1, '!');
    b_lchar(buf, 2, 0);
    if (strlen(buf) != 2) return(6);
    if (strcmp(buf, "B!") != 0) return(7);

    b_lchar(buf, 6, 11);
    b_lchar(buf, 7, 22);
    b_lchar(buf, 8, 33);
    b_lchar(buf, 9, 44);
    b_lchar(buf, 7, 99);
    if (b_char(buf, 6) != 11) return(8);
    if (b_char(buf, 7) != 99) return(9);
    if (b_char(buf, 8) != 33) return(10);
    if (b_char(buf, 9) != 44) return(11);

    b_lchar(buf, 10, 128);
    b_lchar(buf, 11, 200);
    b_lchar(buf, 12, 255);
    if (b_char(buf, 10) != 128) return(12);
    if (b_char(buf, 11) != 200) return(13);
    if (b_char(buf, 12) != 255) return(14);
    if ((b_char(buf, 10) & 192) != 128) return(15);

    b_lchar(buf, 13, 300);
    if (b_char(buf, 13) != 44) return(16);
    if (b_char(buf + 6, 3) != 44) return(17);

    b_lchar(local_buf, 0, 'O');
    b_lchar(local_buf, 1, 'K');
    b_lchar(local_buf, 2, 0);
    if (strcmp(local_buf, "OK") != 0) return(18);

    free(buf);
    return(70);
}