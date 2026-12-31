helper(n) {
    auto sum;
    sum = 0;
loop:
    if (n <= 0) goto done;
    sum =+ n;
    n--;
    goto loop;
done:
    return(sum);
}

main() {
    extrn helper;
    auto x, i, j, r1, r2, r3, r4, r5, r6;

    r1 = 10;
    goto skip;
    r1 = 99;
skip:
    r1 =+ 5;

    i = 1;
    r2 = 0;
loop:
    r2 =+ i;
    i++;
    if (i <= 5) goto loop;

    r3 = 0;
    i = 0;
    while (i < 5) {
        j = 0;
        while (j < 5) {
            if (i == 2 & j == 3) goto out;
            r3++;
            j++;
        }
        i++;
    }
out:

    r4 = 0;
    goto second;
first:
    r4 =+ 100;
second /* ok */ :
third:
    r4 =+ 7;
    goto end4;
    r4 =+ 100;
end4: ;

    x = 12;
    goto lx;
    x = 99;
lx:
    r5 = x;
    r6 = helper(6);

    return(r1 + r2 + r3 + r4 + r5 + r6);
}