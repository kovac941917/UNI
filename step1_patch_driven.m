%% STEP 1 - Patch driven a lambda/4 (sola patch inferiore)
% Obiettivo della traccia: risonanza vicina al bordo superiore della banda.
clear; close all; clc;

%% Specifiche (gruppo N = 6)
c  = physconst('LightSpeed');
fN = 2.60e9;                     % Frequenza centrale [Hz]
fL = 0.85*fN;                    % Bordo inferiore: 2.21 GHz
fH = 1.15*fN;                    % Bordo superiore: 2.99 GHz
Z0 = 50;                         % Impedenza di riferimento [ohm]
lambda0 = c/fN;
dimMax  = 0.3*lambda0;           % Limite su L, W, H: 34.6 mm

fr1 = 2.95e9;                    % Risonanza obiettivo, poco sotto fH [Hz]
lambda0 = c/fr1;

%% Materiale: ROHACELL 31 HF (Evonik), dati a 2.5 GHz
epsr1     = 3.38; %RO4003C
tandelta = 0.0021;

%% Dimensioni scelte
h1 = 1.524;                        % Altezza h1 [m]
W1 = 34.36e-3;                       % Larghezza W1 [m]

%% Stima analitica di L1 e del feed
epseff = (epsr1+1)/2 + ((epsr1-1)/2)/sqrt(1 + 12*h1/W1);
DeltaL = 0.412*h1 * (epseff+0.3)*(W1/h1+0.264) / ((epseff-0.258)*(W1/h1+0.8));
L_an   = c/(4*fr1*sqrt(epseff)) - DeltaL;        % Un solo bordo aperto

k1    = 2*pi/lambda1;
GF    = W/(120*lambda1) * (1 - (k1*h)^2/24);     % Conduttanza di una slot
beta1 = k1*sqrt(epseff);
d_an  = asin(sqrt(Z0*GF))/beta1;                 % Distanza feed-corto

%% Valori accordati (gli unici due da ritoccare)
L1 = 13.59e-3;                     % Aumenta L -> la risonanza scende
d = 3.51e-3;                        % Distanza feed-corto: regola l'adattamento

fprintf('Limite dimensioni 0.3*lambda0 = %.1f mm\n', dimMax*1e3);
fprintf('epseff = %.3f, DeltaL = %.1f mm, R al bordo = %.0f ohm\n', ...
        epseff, DeltaL*1e3, 1/GF);
fprintf('L1:         formula %.1f mm, accordata %.1f mm\n', L_an*1e3, L*1e3);
fprintf('Feed-corto: formula %.1f mm, accordata %.1f mm\n', d_an*1e3, d*1e3);

%% Antenna
Patch = pifa;
Patch.Length            = L1;
Patch.Width             = W1;
Patch.Height            = h1;
Patch.GroundPlaneLength = lambda0;       % Massa grande (par. 2.1 della traccia)
Patch.GroundPlaneWidth  = lambda0;
Patch.ShortPinWidth     = W1;             % Corto su tutto il lato x = -L/2
Patch.FeedOffset        = [-L/2 + d, 0];
Patch.Substrate = dielectric('Name', 'ROHACELL31HF', 'EpsilonR', epsr, ...
                             'LossTangent', tandelta);
Patch.Conductor = metal('Copper');

figure; show(Patch);
figure; mesh(Patch, 'MaxEdgeLength', lambda0/15);

%% Parametri S
f = 2.4e9:0.04e9:3.4e9;          % 26 frequenze
S = sparameters(Patch, f, Z0);
S11_dB = 20*log10(abs(squeeze(rfparam(S, 1, 1))));

[S11_min, i] = min(S11_dB);
fprintf('\nRisonanza: %.2f GHz (obiettivo %.2f), S11 = %.1f dB\n', ...
        f(i)/1e9, fr1/1e9, S11_min);

figure;
plot(f/1e9, S11_dB, 'b-o', 'LineWidth', 1.5); grid on;
yline(-10, 'r--', '-10 dB');
xline(fL/1e9, 'k:', 'f_L'); xline(fH/1e9, 'k:', 'f_H');
xlim([2.1 3.5]);
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]');
title('Patch driven');

figure; smithplot(S);

%% Diagrammi (togli il commento quando S11 va bene)
% figure; pattern(Patch, fr1);
% figure; current(Patch, fr1);
