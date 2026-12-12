counter 10;

add_to_counter(delta) {
    extrn counter;
    counter = counter + delta;
}

main() {
    extrn counter;
    add_to_counter(7);
    return(counter);
}