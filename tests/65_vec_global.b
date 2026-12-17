gvec[5];

fill_vec() {
    extrn gvec;
    auto i;
    i = 0;
    while (i < 5) {
        gvec[i] = (i + 1) * 3;
        i = i + 1;
    }
}

main() {
    extrn gvec;
    auto i, sum;
    fill_vec();
    i = 0;
    sum = 0;
    while (i < 5) {
        sum = sum + gvec[i];
        i = i + 1;
    }
    return(sum);
}
