# ============================================================
# lig4_main_jogarpeca.asm
# Lig4 8x8 - main + jogarPeca + verificarVitoria + verificarEmpate
#
# Usa SOMENTE as 16 instrucoes do processador do Logisim:
# add, sub, mul, div, and, or, sll, srl, jr, syscall,
# addi, lw, sw, beq, j, jal
#
# Configuracao do Mars (Tools -> Bitmap Display):
#   Unit Width/Height = 32, Display Width/Height = 256,
#   Base address = 0x10010000 (static data) -> Connect to MIPS
#
# CONVENCAO DE REGISTRADORES
#   $a0,$a1 = argumentos   $v0 = retorno   $ra = retorno do jal
#   $t0-$t9 = temporarios (qualquer funcao pode sobrescrever)
#   $s0 = turno (0 = azul, 1 = vermelho)
#   $s1 = cor azul      (0x000000FF)
#   $s2 = cor vermelha  (0x00FF0000)
#   $s3 = cor do jogador atual
#   $s4 = coluna digitada
#   $s7 = base do display
#
# TABULEIRO: vazio = 0 | linha 0 = topo | linha 7 = fundo
# ENDERECO DO LED = base + ((linha*8) + coluna) * 4
# ============================================================

.text

# ------------------------------------------------------------
# main
# ------------------------------------------------------------
main:
    # base do display: 0x10010000 (sem lui: 0x1001 << 16)
    addi $s7, $zero, 0x1001
    sll  $s7, $s7, 16

    # cores
    addi $s1, $zero, 255          # azul     = 0x000000FF
    addi $s2, $zero, 255
    sll  $s2, $s2, 16             # vermelho = 0x00FF0000

    add  $s0, $zero, $zero        # turno = 0

loop:
    # if (verificarEmpate()) -> fim com empate
    jal  verificarEmpate
    addi $t0, $zero, 1
    beq  $v0, $t0, fim_empate

    # cor do jogador atual: turno 0 = azul, turno 1 = vermelho
    beq  $s0, $zero, cor_azul
    add  $s3, $zero, $s2
    j    le_coluna
cor_azul:
    add  $s3, $zero, $s1

le_coluna:
    # scanf("%d", &coluna)  ->  syscall 5 (le inteiro, resultado em $v0)
    addi $v0, $zero, 5
    syscall
    add  $s4, $zero, $v0

    # if (coluna < 0) -> invalida
    srl  $t0, $s4, 31             # 1 se coluna for negativa
    beq  $t0, $zero, testa_max
    j    loop                     # negativa: volta sem trocar o turno
testa_max:
    # if (coluna >= 8) -> invalida
    addi $t1, $s4, -8             # coluna - 8
    srl  $t1, $t1, 31             # 1 se coluna < 8 (valida)
    beq  $t1, $zero, loop         # coluna >= 8: volta sem trocar o turno

    # if (jogarPeca(coluna, cor))
    add  $a0, $zero, $s4
    add  $a1, $zero, $s3
    jal  jogarPeca
    beq  $v0, $zero, loop         # coluna cheia: volta sem trocar o turno

    # vitoria = verificarVitoria(cor)
    add  $a0, $zero, $s3
    jal  verificarVitoria
    addi $t0, $zero, 1
    beq  $v0, $t0, fim_vitoria

    # turno = 1 - turno
    addi $t0, $zero, 1
    sub  $s0, $t0, $s0
    j    loop

fim_vitoria:
    # TODO (grupo): o circuito nao imprime texto. Se quiserem, sinalizem
    # a vitoria no display. Por enquanto o tabuleiro final fica visivel.
    j    fim

fim_empate:
    # TODO (grupo): idem para o empate.
    j    fim

fim:
    addi $v0, $zero, 10           # syscall 10 = encerra o programa
    syscall

# ------------------------------------------------------------
# jogarPeca
#   entrada: $a0 = coluna, $a1 = cor
#   saida:   $v0 = 1 (jogou) ou 0 (coluna cheia)
# Percorre a coluna de baixo (linha 7) para cima (linha 0) e
# grava a cor no primeiro LED vazio (valor 0).
# ------------------------------------------------------------
jogarPeca:
    addi $t0, $zero, 7            # i = 7 (fundo)
jp_loop:
    addi $t1, $zero, -1
    beq  $t0, $t1, jp_cheia       # i == -1: nao achou vazio

    sll  $t2, $t0, 3              # i * 8
    add  $t2, $t2, $a0            # + coluna
    sll  $t2, $t2, 2              # * 4
    add  $t2, $t2, $s7            # + base do display
    lw   $t3, 0($t2)              # cor atual do LED
    beq  $t3, $zero, jp_acha      # vazio? entao joga aqui

    addi $t0, $t0, -1             # i--
    j    jp_loop

jp_acha:
    sw   $a1, 0($t2)              # acende o LED com a cor do jogador
    addi $v0, $zero, 1
    jr   $ra

jp_cheia:
    add  $v0, $zero, $zero
    jr   $ra

# ------------------------------------------------------------
# lerLED (auxiliar compartilhada com as verificacoes)
#   entrada: $a0 = linha, $a1 = coluna
#   saida:   $v0 = cor do LED
# ------------------------------------------------------------
lerLED:
    sll  $t0, $a0, 3
    add  $t0, $t0, $a1
    sll  $t0, $t0, 2
    add  $t0, $t0, $s7
    lw   $v0, 0($t0)
    jr   $ra

# ------------------------------------------------------------
# verificarVitoria + verificarEmpate
# ------------------------------------------------------------

verificarVitoria:
    add $t2, $s7, $zero # base do tabuleiro
    addi $t3, $zero, 8 # linhas e colunas
    addi $t6, $zero, 5 # limite exclusivo para iniciar uma sequência de 4
    beq $a0, $zero, return_sem_vitoria

    # verifica horizontais
    addi $t0, $zero, 0 # i = 0

    for_horizontal_i:
        beq $t0, $t3, fim_for_horizontal_i

        addi $t1, $zero, 0 # j = 0

        for_horizontal_j:
            beq $t1, $t6, fim_for_horizontal_j

            # endereço de tabuleiro
            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2 # 4 bytes por casa
            add $t4, $t4, $t2

            # if: cada passo avança uma coluna à direita
            lw $t5, 0($t4)
            beq $t5, $a0, peca_2_horizontal
            j incremento_horizontal_j

            peca_2_horizontal:
                lw $t5, 4($t4)
                beq $t5, $a0, peca_3_horizontal
                j incremento_horizontal_j

            peca_3_horizontal:
                lw $t5, 8($t4)
                beq $t5, $a0, peca_4_horizontal
                j incremento_horizontal_j

            peca_4_horizontal:
                lw $t5, 12($t4)
                beq $t5, $a0, return_vitoria

            incremento_horizontal_j:
                addi $t1, $t1, 1 # j++
                j for_horizontal_j

        fim_for_horizontal_j:
            addi $t0, $t0, 1 # i++
            j for_horizontal_i

    fim_for_horizontal_i:

    # verifica verticais
    addi $t0, $zero, 0 # i = 0

    for_vertical_i:
        beq $t0, $t6, fim_for_vertical_i

        addi $t1, $zero, 0 # j = 0

        for_vertical_j:
            beq $t1, $t3, fim_for_vertical_j

            # endereço de tabuleiro
            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2 # 4 bytes por casa
            add $t4, $t4, $t2

            # if: cada passo avança uma linha abaixo
            lw $t5, 0($t4)
            beq $t5, $a0, peca_2_vertical
            j incremento_vertical_j

            peca_2_vertical:
                lw $t5, 32($t4)
                beq $t5, $a0, peca_3_vertical
                j incremento_vertical_j

            peca_3_vertical:
                lw $t5, 64($t4)
                beq $t5, $a0, peca_4_vertical
                j incremento_vertical_j

            peca_4_vertical:
                lw $t5, 96($t4)
                beq $t5, $a0, return_vitoria

            incremento_vertical_j:
                addi $t1, $t1, 1 # j++
                j for_vertical_j

        fim_for_vertical_j:
            addi $t0, $t0, 1 # i++
            j for_vertical_i

    fim_for_vertical_i:

    # verifica diagonais principais
    addi $t0, $zero, 0 # i = 0

    for_diagonal_principal_i:
        beq $t0, $t6, fim_for_diagonal_principal_i

        addi $t1, $zero, 0 # j = 0

        for_diagonal_principal_j:
            beq $t1, $t6, fim_for_diagonal_principal_j

            # endereço de tabuleiro
            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2 # 4 bytes por casa
            add $t4, $t4, $t2

            # if: cada passo avança uma linha abaixo e uma coluna à direita
            lw $t5, 0($t4)
            beq $t5, $a0, peca_2_diagonal_principal
            j incremento_diagonal_principal_j

            peca_2_diagonal_principal:
                lw $t5, 36($t4)
                beq $t5, $a0, peca_3_diagonal_principal
                j incremento_diagonal_principal_j

            peca_3_diagonal_principal:
                lw $t5, 72($t4)
                beq $t5, $a0, peca_4_diagonal_principal
                j incremento_diagonal_principal_j

            peca_4_diagonal_principal:
                lw $t5, 108($t4)
                beq $t5, $a0, return_vitoria

            incremento_diagonal_principal_j:
                addi $t1, $t1, 1 # j++
                j for_diagonal_principal_j

        fim_for_diagonal_principal_j:
            addi $t0, $t0, 1 # i++
            j for_diagonal_principal_i

    fim_for_diagonal_principal_i:

    # verifica diagonais secundárias
    addi $t0, $zero, 3 # i = 3

    for_diagonal_secundaria_i:
        beq $t0, $t3, fim_for_diagonal_secundaria_i

        addi $t1, $zero, 0 # j = 0

        for_diagonal_secundaria_j:
            beq $t1, $t6, fim_for_diagonal_secundaria_j

            # endereço de tabuleiro
            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2 # 4 bytes por casa
            add $t4, $t4, $t2

            # if: cada passo avança uma linha acima e uma coluna à direita
            lw $t5, 0($t4)
            beq $t5, $a0, peca_2_diagonal_secundaria
            j incremento_diagonal_secundaria_j

            peca_2_diagonal_secundaria:
                lw $t5, -28($t4)
                beq $t5, $a0, peca_3_diagonal_secundaria
                j incremento_diagonal_secundaria_j

            peca_3_diagonal_secundaria:
                lw $t5, -56($t4)
                beq $t5, $a0, peca_4_diagonal_secundaria
                j incremento_diagonal_secundaria_j

            peca_4_diagonal_secundaria:
                lw $t5, -84($t4)
                beq $t5, $a0, return_vitoria

            incremento_diagonal_secundaria_j:
                addi $t1, $t1, 1 # j++
                j for_diagonal_secundaria_j

        fim_for_diagonal_secundaria_j:
            addi $t0, $t0, 1 # i++
            j for_diagonal_secundaria_i

    fim_for_diagonal_secundaria_i:

    # return 0
    return_sem_vitoria:
        addi $v0, $zero, 0
        jr $ra

    # return 1
    return_vitoria:
        addi $v0, $zero, 1
        jr $ra
# >>> FIM: codigo do colega <<<

verificarEmpate:                  # -> $v0 = 1 se tabuleiro cheio
    addi $t1, $zero, 0 # j = 0
    addi $t3, $zero, 8 # colunas

    for_empate_j:
        beq $t1, $t3, fim_for_empate_j

        # endereço de tabuleiro[0][j]
        sll $t4, $t1, 2
        add $t4, $t4, $s7
        lw $t5, 0($t4)
        beq $t5, $zero, return_sem_empate

        addi $t1, $t1, 1 # j++
        j for_empate_j

    fim_for_empate_j:
        addi $v0, $zero, 1
        jr $ra

    return_sem_empate:
        addi $v0, $zero, 0
        jr $ra

# ------------------------------------------------------------
# DADOS
# display: reserva os 256 bytes do Bitmap Display (base 0x10010000)
# ------------------------------------------------------------
.data
tabuleiro:
display:   .space 256
