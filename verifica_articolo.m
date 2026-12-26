%% Verifica del metodo sull'antenna dell'articolo
% J. Ollikainen, M. Fischer, P. Vainikainen, "Thin dual-resonant stacked
% shorted patch antenna for mobile communications", Electronics Letters, 1999.
%
% Rifaccio con il mio metodo un'antenna gia' costruita e misurata:
%   Prova 1: patch inferiore da sola. Trovo L1 e la confronto con i 26 mm veri.
%   Prova 2: antenna completa. Confronto risonanze e banda con le misure.

clear; close all; clc

%% 1) Dati dell'articolo
c  = 3e8;                      % velocita' della luce [m/s]
Z0 = 50;                       % impedenza di riferimento [ohm]

epsr = 2.33;                   % RT/duroid 5870, uguale nei due strati
tand = 0.0012;
h1   = 1.6e-3;                 % massa - patch inferiore [m]
h2   = 2.4e-3;                 % patch inferiore - patch superiore [m]
W    = 30e-3;                  % larghezza delle due patch
L1_art = 26e-3;                % patch inferiore
L2_art = 25e-3;                % patch superiore
d      = 9.5e-3;               % distanza del feed dal corto
Lg = 65e-3;  Wg = 40e-3;       % massa

f1_target = 1.75e9;            % gli autori accordano la inferiore a circa 1.75 GHz
fc_art    = 1.798e9;           % centro banda misurato
FBW_art   = 9.6;               % banda misurata a -10 dB [%]
f_minimi_art = [1.745 1.865];  % i due minimi di S11, letti a occhio dalla Fig. 2 [GHz]

lambda0 = c/1.8e9;
lato    = lambda0/28;          % stessa regola di mesh del mio progetto, circa 6 mm

%% 2) Prova 1: L1 dalle formule
epseff = (epsr+1)/2 + (epsr-1)/2*(1+12*h1/W)^(-1/2);
DeltaL = 0.412*h1*(epseff+0.3)*(W/h1+0.264)/((epseff-0.258)*(W/h1+0.8));
L1     = c/(4*f1_target*sqrt(epseff)) - DeltaL;
fprintf('--- Prova 1: patch inferiore da sola ---\n');
fprintf('L1 dalle formule = %.1f mm (articolo %.1f mm)\n', L1*1e3, L1_art*1e3);

Patch = pifa;
Patch.Length            = L1;
Patch.Width             = W;
Patch.Height            = h1;
Patch.GroundPlaneLength = Lg;
Patch.GroundPlaneWidth  = Wg;
Patch.ShortPinWidth     = W;           % corto su tutto il lato x = -L/2
Patch.FeedOffset        = [-L1/2 + d, 0];
Patch.Substrate = dielectric('Name', 'RT5870', 'EpsilonR', epsr, ...
                             'LossTangent', tand, 'Thickness', h1);
Patch.Conductor = metal('Copper');

figure; show(Patch); title('Prova 1 - patch inferiore da sola')

%% 3) Prova 1: correggo L1 finche' risuona a 1.75 GHz
% Stesso ciclo del mio progetto. Qui la banda e' stretta, quindi passi piu' fini.
f_scan  = f1_target + (-200:25:200)*1e6;
L_prove = [];
f_prove = [];
L_nuova = L1;

for giro = 1:5
    Patch.Length     = L_nuova;
    Patch.FeedOffset = [-L_nuova/2 + d, 0];
    [f_ris, S11_ris] = trovaRisonanza(Patch, f_scan, Z0, lato);
    fprintf('  prova %d: L1 = %.2f mm, risonanza %.3f GHz, S11 = %.1f dB\n', ...
            giro, L_nuova*1e3, f_ris/1e9, S11_ris);
    L_prove(end+1) = L_nuova;  %#ok<SAGROW>
    f_prove(end+1) = f_ris;    %#ok<SAGROW>

    if abs(f_ris - f1_target) <= 6e6           % il passo fine e' 5 MHz
        break
    end
    L_nuova = (L_nuova + DeltaL)*f_ris/f1_target - DeltaL;
end
[~, i] = min(abs(f_prove - f1_target));
L1_mio = L_prove(i);
fprintf('L1 trovata = %.2f mm, articolo %.2f mm, scarto %+.1f %%\n', ...
        L1_mio*1e3, L1_art*1e3, 100*(L1_mio/L1_art - 1));

%% 4) Prova 2: antenna completa con le misure dell'articolo
% Uso pcbStack perche' qui il substrato copre tutta la massa (Fig. 1a).
% customAntenna accetta solo i materiali del catalogo, dove eps_r = 2.33 non c'e'.
x_corto = -L1_art/2;                   % cosi' la patch sta al centro della massa
y_via   = linspace(-14e-3, 14e-3, 11)';     % 11 via da 1 mm, come nell'articolo
bordo   = 1e-3;                        % metallo oltre il centro dei via

sotto = dielectric('Name', 'RT5870_h1', 'EpsilonR', epsr, 'LossTangent', tand, 'Thickness', h1);
sopra = dielectric('Name', 'RT5870_h2', 'EpsilonR', epsr, 'LossTangent', tand, 'Thickness', h2);
massa     = antenna.Rectangle('Length', Lg, 'Width', Wg);
inferiore = antenna.Rectangle('Length', L1_art + bordo, 'Width', W, ...
                              'Center', [x_corto + (L1_art - bordo)/2, 0]);

f = [1.55 1.60 1.65, 1.68:0.01:1.92, 1.95 2.00]*1e9;

% Come gli autori: parto da due patch uguali (26 mm), poi accorcio la superiore
L2_prove = [L1_art, L2_art];
S11_B    = zeros(numel(f), numel(L2_prove));
S_B      = cell(1, numel(L2_prove));

fprintf('\n--- Prova 2: antenna completa ---\n');
for n = 1:numel(L2_prove)
    superiore = antenna.Rectangle('Length', L2_prove(n) + bordo, 'Width', W, ...
                                  'Center', [x_corto + (L2_prove(n) - bordo)/2, 0]);
    ant = pcbStack;
    ant.BoardShape     = massa;
    ant.BoardThickness = h1 + h2;
    ant.Layers         = {superiore, sopra, inferiore, sotto, massa};
    ant.FeedLocations  = [x_corto + d, 0, 3, 5];     % dalla patch inferiore alla massa
    ant.FeedDiameter   = 1.27e-3;                    % pin SMA, l'articolo non lo dice
    uno = ones(size(y_via));
    ant.ViaLocations   = [x_corto*uno, y_via, 1*uno, 3*uno;
                          x_corto*uno, y_via, 3*uno, 5*uno];
    ant.ViaDiameter    = 1e-3*ones(1, 2*numel(y_via));
    ant.Conductor      = metal('Copper');

    info   = mesh(ant, 'MaxEdgeLength', lato);
    S_B{n} = sparameters(ant, f, Z0);
    S11_B(:,n) = 20*log10(abs(rfparam(S_B{n}, 1, 1)));
    fprintf('  L2 = %.0f mm: calcolata\n', L2_prove(n)*1e3);
end
figure; show(ant); title('Prova 2 - antenna dell''articolo')

%% 5) Confronto con le misure
S11 = S11_B(:,2);                      % L2 = 25 mm, l'antenna finale
[fa, fb] = banda(f, S11);
fc  = (fa + fb)/2;
FBW = 100*(fb - fa)/fc;

% Minimi di S11: punti piu' bassi dei due vicini
k = find(S11(2:end-1) < S11(1:end-2) & S11(2:end-1) < S11(3:end) & S11(2:end-1) < -10) + 1;

% Il mio simulatore FDTD, stesse misure
f_fdtd   = [1.530 1.557 1.584 1.611 1.638 1.665 1.692 1.719 1.746 1.773 ...
          1.800 1.827 1.854 1.881 1.908 1.935 1.962 1.989 2.016];
S11_fdtd = [-0.4 -0.5 -0.7 -1.3 -1.8 -2.8 -5.4 -9.5 -16.9 -20.7 ...
          -13.2 -18.8 -8.2 -1.6 0.0 -0.1 -0.5 -0.0 -0.2];
[fa_F, fb_F] = banda(f_fdtd*1e9, S11_fdtd);

fprintf('\n=== CONFRONTO ===\n');
fprintf('                       MATLAB    FDTD    articolo (misure)\n');
fprintf('Centro banda [GHz]     %.3f    %.3f    %.3f\n', fc/1e9, (fa_F+fb_F)/2e9, fc_art/1e9);
fprintf('Banda a -10 dB [%%]      %.1f      %.1f      %.1f\n', FBW, 200*(fb_F-fa_F)/(fa_F+fb_F), FBW_art);
fprintf('Minimi di S11 [GHz]   MATLAB: %s   articolo: %s\n', ...
        sprintf('%.2f ', f(k)/1e9), sprintf('%.2f ', f_minimi_art));
fprintf('Scarto sul centro banda: %+.1f %%\n', 100*(fc/fc_art - 1));

figure; plot(f/1e9, S11_B(:,1), '--', 'LineWidth', 1.2); hold on
plot(f/1e9, S11, 'LineWidth', 1.8);
plot(f_fdtd, S11_fdtd, ':', 'LineWidth', 1.5);
xline(fc_art/1e9*(1 + [-1 1]*FBW_art/200), '--k');
xline(f_minimi_art, ':b'); yline(-10, ':r'); hold off; grid on; xlim([1.55 2])
legend('MATLAB, L2 = 26 mm', 'MATLAB, L2 = 25 mm', 'FDTD, L2 = 25 mm', 'Location', 'southwest')
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]')
title('Nero: banda misurata. Blu: minimi misurati')

figure; smithplot(S_B{1}); title('Carta di Smith, L2 = 26 mm')
figure; smithplot(S_B{2}); title('Carta di Smith, L2 = 25 mm')

%% 6) Guadagno realizzato verso l'alto
G = pattern(ant, fc_art, 0, 90, 'Type', 'realizedgain');
fprintf('Guadagno realizzato a %.3f GHz: %.1f dBi (articolo: guadagno 3.8 +/- 1.1 dBi)\n', fc_art/1e9, G);

%% ================= FUNZIONI (lasciarle in fondo al file) =================
function [f_ris, S11_ris] = trovaRisonanza(ant, f, Z0, lato)
% Rifa' la mesh e cerca il minimo di |S11|: scansione larga, poi passo di 5 MHz.
info = mesh(ant, 'MaxEdgeLength', lato); %#ok<NASGU>
S11  = abs(rfparam(sparameters(ant, f, Z0), 1, 1));
[~, i] = min(S11);

passo  = f(2) - f(1);
f_fine = linspace(f(i)-passo, f(i)+passo, 2*round(passo/5e6)+1);
S11    = abs(rfparam(sparameters(ant, f_fine, Z0), 1, 1));
[S11_ris, i] = min(S11);
S11_ris = 20*log10(S11_ris);
f_ris   = f_fine(i);
end

function [fa, fb] = banda(f, S11)
% Estremi della banda sotto -10 dB attorno al minimo di S11
ff = linspace(f(1), f(end), 4001);
s  = interp1(f, S11, ff);
[~, i] = min(s);
if s(i) > -10
    fa = NaN;  fb = NaN;
    return
end
prima = find(s(1:i) > -10, 1, 'last');
dopo  = i - 1 + find(s(i:end) > -10, 1, 'first');
if isempty(prima), prima = 1; end
if isempty(dopo),  dopo  = numel(ff); end
fa = ff(prima);
fb = ff(dopo);
end
