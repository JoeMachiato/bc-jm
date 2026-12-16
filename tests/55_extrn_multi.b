g1 10;
g2 20;
g3 3;

update_globals() {
    extrn g1, g2, g3;
    g1 = g1 + 5;
    g2 = g2 - 4;
    g3 = g3 * 2;
}

main() {
    extrn g1, g2, g3;
    update_globals();
    return(g1 + g2 + g3);
}
