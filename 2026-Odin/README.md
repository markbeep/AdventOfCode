Add day inputs under `days/{DD}.txt` (i.e. `days/02.txt`)

## Run program:

```sh
odin run -file 02.odin
# optimized build + statically linked
odin run -file -o:speed -extra-linker-flags:-static 02.odin
```

## Run tests:

```sh
odin test -file 02.odin
```
