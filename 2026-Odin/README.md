Add day inputs under `days/{DD}.txt` (i.e. `days/02.txt`)

## Run program:

```sh
odin run -file 02.odin
# optimized build + statically linked
odin build -file -o:aggressive -extra-linker-flags:-static -no-bounds-check 02.odin
```

## Run tests:

```sh
odin test -file 02.odin
```
