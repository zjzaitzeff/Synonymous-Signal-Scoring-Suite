Matthew Cloward took the following steps on 25/02/25
1. miRanda 3.3a was downloaded from [a web archive](https://web.archive.org/web/20200616220032/http://www.microrna.org/microrna/getDownloads.do) by clicking on miRanda-aug2010 near the bottom of the page.
2. I copied the tar.gz to the supercomputer. I then ran
```
tar -xvzf miRanda-aug2010.tar.gz
```
3. The code is old enough that it didn't compile correctly without some changes. I had to change [miranda.h](./miRanda-3.3a/src/miranda.h) and [miranda.c](./miRanda-3.3a/src/miranda.c). I copied all the variable definitions from miranda.c to miranda.h and then added "extern" before each of the variables defined at the top of miranda.h.
4. I then ran 
```
make clean
./configure
```
5. I then ran 
```
make CFLAGS="-fcommon"
```

The steps above resulted in the executable, [miranda](./miRanda-3.3a/src/miranda), which can be copied elsewhere!
I copied the file to the directory of this README, renaming it miranda (instead of miRanda).
```
cp src/miranda ../miranda 
```

You can see the help screen by running:
```
./miranda --help
```
Or going to their [online help manual](https://web.archive.org/web/20200619134218/http://cbio.mskcc.org/microrna_data/manual.html)

You can also test it on an example (miRNA first, then mRNA):
```
./miranda miRanda-3.3a/examples/bantam_stRNA.fasta miRanda-3.3a/examples/hid_UTR.fasta -out example_output.txt
```