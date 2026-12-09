# Lig4 8x8 (Logisim - 16 instrucoes)
#
# Registradores fixos:
# $s0 = turno (0 azul, 1 vermelho)
# $s1 = azul (0x000000FF) | $s2 = vermelho (0x00FF0000)
# $s3 = cor atual | $s4 = coluna lida
# $s7 = base do display (0x10010000)
#
# Tabuleiro: 0 = vazio, linha 0 = topo, linha 7 = fundo
# Endereco = base + ((linha * 8) + coluna) * 4

.text
main:
    # carrega 0x10010000 sem usar lui
    addi $s7, $zero, 0x1001
    sll  $s7, $s7, 16

    # cores dos jogadores
    addi $s1, $zero, 255          # azul
    addi $s2, $zero, 255
    sll  $s2, $s2, 16             # vermelho

    add  $s0, $zero, $zero        # comeca no azul

loop:
    # checa empate antes da jogada
    jal  verificarEmpate
    addi $t0, $zero, 1
    beq  $v0, $t0, fim_empate

    # define a cor do turno
    beq  $s0, $zero, cor_azul
    add  $s3, $zero, $s2
    j    le_coluna
cor_azul:
    add  $s3, $zero, $s1

le_coluna:
    addi $v0, $zero, 5
    syscall
    add  $s4, $zero, $v0
    # rejeita negativo (bit de sinal = 1)
    srl  $t0, $s4, 31       
    beq  $t0, $zero, testa_max
    j    loop               
testa_max:
    # rejeita >= 8
    addi $t1, $s4, -8          
    srl  $t1, $t1, 31           
    beq  $t1, $zero, loop     

    # tenta colocar a peca na coluna
    add  $a0, $zero, $s4
    add  $a1, $zero, $s3
    jal  jogarPeca
    beq  $v0, $zero, loop         # se a coluna estiver cheia, pede outra

    # checa se o jogador atual venceu
    add  $a0, $zero, $s3
    jal  verificarVitoria
    addi $t0, $zero, 1
    beq  $v0, $t0, fim_vitoria

    # alterna turno (0 <-> 1)
    addi $t0, $zero, 1
    sub  $s0, $t0, $s0
    j    loop

fim_vitoria:
    j    fim

fim_empate:
    j    fim

fim:
    addi $v0, $zero, 10
    syscall

# jogarPeca($a0 = coluna, $a1 = cor) -> retorna 1 se jogou, 0 se cheia
jogarPeca:
    addi $t0, $zero, 7            # comeca de baixo (linha 7)
jp_loop:
    addi $t1, $zero, -1
    beq  $t0, $t1, jp_cheia       # passou do topo, coluna cheia

    sll  $t2, $t0, 3
    add  $t2, $t2, $a0
    sll  $t2, $t2, 2
    add  $t2, $t2, $s7
    lw   $t3, 0($t2)
    beq  $t3, $zero, jp_acha      # achou casa vazia

    addi $t0, $t0, -1
    j    jp_loop

jp_acha:
    sw   $a1, 0($t2)              # grava a cor no LED
    addi $v0, $zero, 1
    jr   $ra

jp_cheia:
    add  $v0, $zero, $zero
    jr   $ra

# lerLED($a0 = linha, $a1 = coluna) -> retorna cor em $v0
lerLED:
    sll  $t0, $a0, 3
    add  $t0, $t0, $a1
    sll  $t0, $t0, 2
    add  $t0, $t0, $s7
    lw   $v0, 0($t0)
    jr   $ra

# verificarVitoria($a0 = cor) -> retorna 1 se ganhou, 0 se nao
verificarVitoria:
    add $t2, $s7, $zero
    addi $t3, $zero, 8            # tamanho do tabuleiro
    addi $t6, $zero, 5            # limite pra caber 4 pecas seguidas
    beq $a0, $zero, return_sem_vitoria

    # horizontais
    addi $t0, $zero, 0

    for_horizontal_i:
        beq $t0, $t3, fim_for_horizontal_i

        addi $t1, $zero, 0

        for_horizontal_j:
            beq $t1, $t6, fim_for_horizontal_j

            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2
            add $t4, $t4, $t2

            # checa 4 casas seguidas na mesma linha (+4 bytes cada)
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
                addi $t1, $t1, 1
                j for_horizontal_j

        fim_for_horizontal_j:
            addi $t0, $t0, 1
            j for_horizontal_i

    fim_for_horizontal_i:

    # verticais
    addi $t0, $zero, 0

    for_vertical_i:
        beq $t0, $t6, fim_for_vertical_i

        addi $t1, $zero, 0

        for_vertical_j:
            beq $t1, $t3, fim_for_vertical_j

            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2
            add $t4, $t4, $t2

            # desce na coluna (+32 bytes por linha)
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
                addi $t1, $t1, 1
                j for_vertical_j

        fim_for_vertical_j:
            addi $t0, $t0, 1
            j for_vertical_i

    fim_for_vertical_i:

    # diagonais descendo pra direita (+36 bytes por passo)
    addi $t0, $zero, 0

    for_diagonal_principal_i:
        beq $t0, $t6, fim_for_diagonal_principal_i

        addi $t1, $zero, 0

        for_diagonal_principal_j:
            beq $t1, $t6, fim_for_diagonal_principal_j

            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2
            add $t4, $t4, $t2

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
                addi $t1, $t1, 1
                j for_diagonal_principal_j

        fim_for_diagonal_principal_j:
            addi $t0, $t0, 1
            j for_diagonal_principal_i

    fim_for_diagonal_principal_i:

    # diagonais subindo pra direita (-28 bytes por passo)
    addi $t0, $zero, 3

    for_diagonal_secundaria_i:
        beq $t0, $t3, fim_for_diagonal_secundaria_i

        addi $t1, $zero, 0

        for_diagonal_secundaria_j:
            beq $t1, $t6, fim_for_diagonal_secundaria_j

            mul $t4, $t0, $t3
            add $t4, $t4, $t1
            sll $t4, $t4, 2
            add $t4, $t4, $t2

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
                addi $t1, $t1, 1
                j for_diagonal_secundaria_j

        fim_for_diagonal_secundaria_j:
            addi $t0, $t0, 1
            j for_diagonal_secundaria_i

    fim_for_diagonal_secundaria_i:

    return_sem_vitoria:
        addi $v0, $zero, 0
        jr $ra

    return_vitoria:
        addi $v0, $zero, 1
        jr $ra

# verifica se a linha do topo esta toda preenchida
verificarEmpate:                
    addi $t1, $zero, 0
    addi $t3, $zero, 8

    for_empate_j:
        beq $t1, $t3, fim_for_empate_j

        sll $t4, $t1, 2
        add $t4, $t4, $s7
        lw $t5, 0($t4)
        beq $t5, $zero, return_sem_empate

        addi $t1, $t1, 1
        j for_empate_j

    fim_for_empate_j:
        addi $v0, $zero, 1
        jr $ra

    return_sem_empate:
        addi $v0, $zero, 0
        jr $ra

.data
tabuleiro:
display:   .space 256             # 8x8 * 4 bytes do display
