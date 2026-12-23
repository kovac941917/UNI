%% ANTENNA COMPLETA: patch driven + patch stacked con parete di corto comune
% Progetto WET 2026-2027 - gruppo N = 6, banda 2.21 - 2.99 GHz
% Parte da prova_patch_pifa.m. L'oggetto pifa ha una sola patch, quindi qui si
% usa pcbStack (come nella sezione "stacked" di Lezione4_Patch.m).
% Obiettivo: S11 con due minimi e sotto -10 dB in tutta la banda (Figura 3).
clear; clc; close all;

%% 1. Specifiche di progetto
N  = 6;
fN = (2000 + 100*N) * 1e6;      % Frequenza centrale [Hz] (2.6 GHz)
fL = 0.85 * fN;                 % Bordo inferiore banda (2.21 GHz)
fH = 1.15 * fN;                 % Bordo superiore banda (2.99 GHz)

c = 3e8;
lambda0 = c / fN;               % Lunghezza d'onda a fN [m] (115.4 mm)
Z0 = 50;                        % Impedenza di riferimento [Ohm]
max_dim = 0.3 * lambda0;        % Limite su L, W, H (34.6 mm)

%% 2. Parametri della Table 1 (sono gli unici valori da modificare)
% --- Patch inferiore (driven) ---
L1 = 15e-3;                     % Lunghezza, dal centro dei via al bordo aperto [m]
W1 = 32e-3;                     % Larghezza [m]

% --- Patch superiore (stacked) ---
L2 = 16.5e-3;                   % Lunghezza, dal centro dei via al bordo aperto [m]
W2 = 28e-3;                     % Larghezza [m]

% --- Altezze ---
h1 = 3.048e-3;                  % Massa -> driven: 2 fogli RO4350B da 1.524 mm [m]
h2 = 8e-3;                      % Driven -> stacked: schiuma [m]

% --- Dielettrici ---
er1   = 3.48;                   % Rogers RO4350B (valore "process" di catalogo)
tand1 = 0.0031;                 % Rogers RO4350B a 2.5 GHz
er2   = 1.07;                   % ROHACELL 71 HF a 2.5 GHz
tand2 = 0.0002;                 % ROHACELL 71 HF a 2.5 GHz (limite massimo)

% --- Feed sulla driven ---
xf = 11e-3;                     % Distanza dal centro dei via [m]
yf = 0;                         % Sull'asse di simmetria [m]

%% 3. Dati costruttivi
Lb = 34e-3;                     % Lato della scheda: massa e dielettrici [m]
d_feed = 1.27e-3;               % Diametro del pin del connettore SMA [m]
d_via  = 1.2e-3;                % Diametro dei via che formano la parete di corto [m]
y_via  = (-12:4:12)' * 1e-3;    % 7 via, uno ogni 4 mm [m]
bordo  = 1.5e-3;                % Metallo oltre il centro dei via [m]
x_via  = -Lb/2 + 2e-3;          % I via sono a 2 mm dal bordo della scheda [m]

% Controllo del vincolo L, W, H < 0.3*lambda0 (dielettrici compresi)
H = h1 + h2;
fprintf('Banda: %.2f - %.2f GHz\n', fL/1e9, fH/1e9);
fprintf('Scheda %.1f x %.1f mm, altezza %.1f mm (limite %.1f mm)\n', ...
        Lb*1e3, Lb*1e3, H*1e3, max_dim*1e3);
if max([Lb, H]) >= max_dim
    warning('Le dimensioni superano il limite 0.3*lambda0.');
end

%% 4. Creazione dell'antenna
sub1 = dielectric('Name', 'RO4350B', 'EpsilonR', er1, ...
                  'LossTangent', tand1, 'Thickness', h1);
sub2 = dielectric('Name', 'ROHACELL71HF', 'EpsilonR', er2, ...
                  'LossTangent', tand2, 'Thickness', h2);

% Le due patch partono dallo stesso bordo (i via) e finiscono a L1 e L2
driven  = antenna.Rectangle('Length', L1 + bordo, 'Width', W1, ...
                            'Center', [x_via + (L1 - bordo)/2, 0]);
stacked = antenna.Rectangle('Length', L2 + bordo, 'Width', W2, ...
                            'Center', [x_via + (L2 - bordo)/2, 0]);
massa   = antenna.Rectangle('Length', Lb, 'Width', Lb);

ant = pcbStack;
ant.Name           = 'Stacked folded patch 2.6 GHz';
ant.BoardShape     = massa;
ant.BoardThickness = h1 + h2;
% Strati dall'alto: 1 = stacked, 2 = schiuma, 3 = driven, 4 = RO4350B, 5 = massa
ant.Layers         = {stacked, sub2, driven, sub1, massa};
ant.FeedLocations  = [x_via + xf, yf, 3, 5];    % dalla driven alla massa
ant.FeedDiameter   = d_feed;

% Parete di corto comune: via dalla stacked alla driven e dalla driven alla massa
uno = ones(size(y_via));
ant.ViaLocations   = [x_via*uno, y_via, 1*uno, 3*uno;
                      x_via*uno, y_via, 3*uno, 5*uno];
ant.ViaDiameter    = d_via * ones(1, 2*numel(y_via));
ant.Conductor      = metal('Copper');

figure('Name', 'Geometria');
show(ant);
title('Patch driven + stacked con parete di corto comune');

%% 5. Mesh e tempo di calcolo
% Se il calcolo e' troppo lento usa 7e-3; per il risultato finale prova 4e-3.
lato_mesh = 5e-3;
figure('Name', 'Mesh');
mesh(ant, 'MaxEdgeLength', lato_mesh);

% 13 punti in banda (fL e fH compresi) e 4 fuori banda
freq = [2.0e9, 2.1e9, linspace(fL, fH, 13), 3.1e9, 3.2e9];

tic;
sparameters(ant, fN, Z0);       % una sola frequenza, per stimare la durata
fprintf('Una frequenza: %.0f s. Stima per %d frequenze: %.1f minuti\n', ...
        toc, numel(freq), toc*numel(freq)/60);

%% 6. Parametri S
s      = sparameters(ant, freq, Z0);
S11    = squeeze(rfparam(s, 1, 1));
S11_dB = 20 * log10(abs(S11));
Zin    = Z0 * (1 + S11) ./ (1 - S11);   % ricavata da S11: nessun altro calcolo

in_banda = freq >= fL - 1 & freq <= fH + 1;
peggiore = max(S11_dB(in_banda));
fprintf('\nS11 peggiore in banda: %.1f dB\n', peggiore);
if peggiore <= -10
    fprintf('Specifica sulla banda rispettata nei punti calcolati.\n');
else
    fprintf('Specifica sulla banda NON rispettata: i parametri vanno ritoccati.\n');
end

%% 7. Grafici: S11, impedenza e carta di Smith
fig = figure('Name', 'Risultati', 'Position', [100 100 1100 350]);

subplot(1,3,1);
plot(freq/fN, S11_dB, 'b-o', 'LineWidth', 1.5); hold on;
yline(-10, 'r--', '-10 dB');
xline(0.85, 'k:'); xline(1.15, 'k:');
grid on; ylim([-35 0]);
xlabel('Frequenza normalizzata f/f_N');
ylabel('|S_{11}| [dB]');
title('Coefficiente di riflessione');

subplot(1,3,2);
plot(freq/1e9, real(Zin), 'b', 'LineWidth', 1.5); hold on;
plot(freq/1e9, imag(Zin), 'r', 'LineWidth', 1.5);
yline(50, 'b:'); yline(0, 'k:');
grid on;
xlabel('Frequenza [GHz]');
ylabel('Impedenza [\Omega]');
legend('Re(Z_{in})', 'Im(Z_{in})', 'Location', 'best');
title('Impedenza di ingresso');

subplot(1,3,3);
smithplot(s);
title('Carta di Smith (50 \Omega)');

saveas(fig, 'risultati_stacked.png');

%% 8. Guadagno realizzato broadside (facoltativo: aggiunge 5 frequenze)
calcola_guadagno = false;       % metti true quando S11 va bene
if calcola_guadagno
    fg = linspace(fL, fH, 5);
    Gr = zeros(size(fg));
    for k = 1:numel(fg)
        % Con materiali con perdite pattern() restituisce il guadagno [dBi]
        G     = pattern(ant, fg(k), 0, 90);
        gamma = interp1(freq, S11.', fg(k));
        Gr(k) = G + 10*log10(1 - abs(gamma)^2);
        fprintf('%.2f GHz: guadagno realizzato %.1f dBi\n', fg(k)/1e9, Gr(k));
    end
    fprintf('Media in banda: %.1f dBi (specifica: almeno 3 dBi)\n', ...
            10*log10(mean(10.^(Gr/10))));
end
