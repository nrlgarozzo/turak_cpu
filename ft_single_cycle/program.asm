//program that i'd like to assemble

.org 00000000;

var k = 0;
var n = 5;
var i = 1;

lw $r0 $r1 $k;
lw $r0 $r2 $n;
lw $r0 $r3 $i;
bgt $r2 $r1 +4;
addu $r1 $r3 $r1;
sw $r0 $r1 $k;
bgt $r1 $r2 -2;
sw $r0 $r1 $k;
bgt $r0 $r2 +0;

end

