acc 0;

add_if_pos(n) {
    extrn acc;
    if (n <= 0) return;
    acc = acc + n;
    return;
}

main() {
    extrn acc;
    add_if_pos(10);
    add_if_pos(-5);
    add_if_pos(0);
    add_if_pos(7);
    return(acc);
}
