# mechas prontas do pack: (qual, azimute, elevação, tamanho, giro, sai, largura). 0 = frente, 90 = esquerda dele
L = []; j = lambda a: rng.uniform(-a, a); qm = lambda: int(rng.integers(5, 9))
for az in (-172, -152, -132, -114, 114, 132, 152, 172): L.append(poe(qm(), az + j(4), -8 + j(5), .074 + j(.010), j(16), 9 + j(6), 1.7))      # nuca, sai por baixo da bandana
for s in (1, -1): L.append(poe(qm(), s * 70, 8, .066, s * -4, 4, 1.25, fundo=.99))                                                     # costeleta na frente da orelha
for az in range(-180, 180, 30):                                                                                   # fileira logo acima da bandana
    if abs(az) > 65: L.append(poe(qm(), az + j(6), 42 + j(4), .070 + j(.010), j(20), 22 + j(7), 2.0))
for az in range(-165, 195, 36): L.append(poe(qm(), az + j(8), 60 + j(5), .098 + j(.012), 10 + j(18), 27 + j(9), 1.9))    # coroa, cai para os lados
for az, g, s in ((-40, 20, 44), (50, -20, 40), (170, 20, 30), (110, 0, 32), (-120, 10, 32), (0, 60, 48), (-165, -20, 40)): L.append(poe(qm(), az, 80, .094 + j(.01), g, s, 1.8))
for az, t, g in ((-62, .112, -4), (-46, .102, 8), (-30, .094, 20), (-14, .090, 26), (2, .086, 18), (16, .088, -10), (32, .096, -16), (48, .106, -6), (62, .110, 2)): L.append(poe(qm(), az, 47, t, g, 13, 1.45))   # franja cobre a bandana na testa
