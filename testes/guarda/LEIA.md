Imita o alocador do Android no PC: bloco acima de 64 KB fica encostado em página proibida, então
qualquer leitura além do fim derruba o jogo na hora, como no celular.

    gcc -O2 -shared -fPIC -o /tmp/guarda.so testes/guarda/guarda.c -ldl
    env LD_PRELOAD=/tmp/guarda.so godot --fixed-fps 60 res://testes/roteiro.tscn -- cenario=sons

Rodar `sons` e `forja_estresse` assim antes de cada APK.
