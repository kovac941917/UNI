clear all
close all
clc

%% ================= PARTE A - STEP 1: PATCH DRIVEN =================
%% Definisco le costanti di progetto
c=physconst('LightSpeed');
Z0=50;
fN=2.6e9;                 % frequenza centrale
fL=0.85*fN;               % inizio banda, 2.21 GHz
fH=1.15*fN;               % fine banda, 2.99 GHz
lambda0=c/fN;
dimMax=0.3*lambda0;       % limite su L, W e H, circa 34.6 mm

fr1=2.95e9;               % risonanza voluta, vicina a fH
lambda1=c/fr1;
f=2.6e9:0.01e9:3.3e9;

%% Definisco il materiale (TMM 4)
epsr1=4.5;
tandelta1=0.0020;
h1=5e-3;
hMAX=0.3*c/(2*pi*fH*sqrt(epsr1))     % limite onde superficiali, lo supero per avere piu' banda
TMM4=dielectric('Name','TMM4','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);

%% Calcolo le dimensioni con le formule
W1=32e-3;                 % scelta a mano, sotto dimMax
epseff1=(epsr1+1)/2+((epsr1-1)/2)/sqrt(1+12*h1/W1);
DeltaL1=h1*0.412*(epseff1+0.3)*(W1/h1+0.264)/((epseff1-0.258)*(W1/h1+0.8));
L_an=lambda1/(4*sqrt(epseff1))-DeltaL1    % patch lambda/4, un solo bordo aperto

% Posizione del feed, misurata dal corto
k1=2*pi/lambda1;
G1=W1/(120*lambda1)*(1-(k1*h1)^2/24);
beta1=k1*sqrt(epseff1);
d_an=asin(sqrt(Z0*G1))/beta1              % viene sotto i 4 mm
d1=4e-3;                                  % uso 4 mm: piu' vicino al corto la mesh da' errore

%% Progetto la patch driven
Patch=pifa();
Patch.Length=L_an;
Patch.Width=W1;
Patch.Height=h1;
Patch.GroundPlaneLength=55e-3;
Patch.GroundPlaneWidth=55e-3;
Patch.ShortPinWidth=W1;                   % corto su tutto il lato
Patch.FeedOffset=[-L_an/2+d1,0];
Patch.Substrate=TMM4;
Patch.Conductor=metal('Copper');

figure()
show(Patch)

%% Imposto la mesh
figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)

%% Calcolo i parametri S con la L1 delle formule
S_an=sparameters(Patch,f,Z0);

%% Accorcio la patch per portare la risonanza a 2.95 GHz
% Se la risonanza e' troppo bassa diminuisco L1, se e' troppo alta la aumento
L1=9.81e-3;
Patch.Length=L1;
Patch.FeedOffset=[-L1/2+d1,0];

figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)
S1=sparameters(Patch,f,Z0);

%% Confronto i parametri S
figure()
rfplot(S_an)
hold on
rfplot(S1)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
legend('L1 delle formule','L1 = 9.81 mm')
title('Step 1 - patch driven')

figure()
smithplot(S1)

%% Leggo risonanza e banda
s11=rfparam(S1,1,1);
S11dB=20*log10(abs(s11));
[S11min,i]=min(S11dB)
f1=f(i)
Zin=Z0*(1+s11(i))/(1-s11(i))
banda=f(S11dB<=-10);
FBW=(max(banda)-min(banda))/f1

%% Visualizzo l'impedenza
figure()
Z=Z0*(1+s11)./(1-s11);
plot(f/1e9,real(Z))
hold on
plot(f/1e9,imag(Z))
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')

%% Visualizzo il diagramma di radiazione
figure()
pattern(Patch,f1,'Type','realizedgain')

%% Visualizzo le correnti
figure()
current(Patch,f1)

%% ================= PARTE B - STEP 2: PATCH STACKED =================
%% 11) Materiale della parassita: ROHACELL 71 HF
epsr2     = 1.07;
h2        = 7.4e-3;            % [m], da confermare a catalogo
Htot      = h1 + h2;           % altezza totale

%% 12) Parassita: stima con le formule
% Sotto ci sono due strati (TMM 4 e schiuma): calcolo una eps_r equivalente
% e riuso le formule della driven. L'accoppiamento tra le patch qui non c'e'.
f2_target = 2.30e9;                            % vicino al bordo basso della banda
W2 = 34e-3;
epsrEq  = Htot/(h1/epsr1 + h2/epsr2);
epseff2 = (epsrEq+1)/2 + (epsrEq-1)/2*(1+12*Htot/W2)^(-1/2);
DeltaL2 = 0.412*Htot*(epseff2+0.3)*(W2/Htot+0.264)/((epseff2-0.258)*(W2/Htot+0.8));
L2an = c/(4*f2_target*sqrt(epseff2)) - DeltaL2;
fprintf('\n--- Parassita, stima analitica (f2 = %.2f GHz) ---\n', f2_target/1e9);
fprintf('eps_r equivalente = %.3f, eps_eff = %.3f, DeltaL = %.2f mm, L2 = %.2f mm\n', ...
    epsrEq, epseff2, DeltaL2*1e3, L2an*1e3);

%% 13) Misure dell'antenna completa
% Trovate ottimizzando insieme L1, L2, h2, feed e massa (FDTD, poi MATLAB).
% Le due patch sono larghe uguali (W2) perche' hanno il corto in comune.
L1s = 15.1e-3;                 % driven
L2s = 18.3e-3;                 % parassita
ds  = 12.0e-3;                 % distanza del feed dal corto
Lgs = 50.3e-3;  Wgs = 36e-3;   % massa
wf  = 2e-3;                    % striscia del feed, come un pin da circa 1 mm

assert(max([L1s L2s W2 Htot]) < dimMax, 'Una dimensione supera 0.3*lambda0');
assert(ds < L1s, 'Il feed deve stare sotto la patch driven');

fprintf('\n             sola driven   antenna completa\n');
fprintf('L1   [mm]      %6.2f        %6.2f\n', L1*1e3, L1s*1e3);
fprintf('W    [mm]      %6.2f        %6.2f\n', W1*1e3, W2*1e3);
fprintf('feed [mm]      %6.2f        %6.2f\n', d1*1e3, ds*1e3);
fprintf('L2   [mm]         -          %6.2f  (formula %.2f)\n', L2s*1e3, L2an*1e3);

%% 14) Modello 3D dell'antenna completa
% Uso customAntenna perche' pifa e pcbStack mettono il dielettrico su tutta la massa.
% Al posto della schiuma c'e' aria: con la schiuma MATLAB dava |S11| > 0 dB.
% Nel FDTD questo cambio sposta |S11| massimo di circa 0.1 dB.
% Attenzione: il TMM4 del catalogo MATLAB ha eps_r = 4.7, non 4.5.
%
% Con alcune mesh MATLAB ignora il dielettrico senza avvisare. Lo controllo
% con Rin a 100 MHz: circa 5.7-6.0 uohm se lo vede, 0.8 uohm se non lo vede.
% Se il controllo fallisce provo la mesh successiva.
Rmin = 5.6e-6;                 % soglia valida solo per queste misure
for lato_B = [2.3 2.4 2.5 2.7 3.0]*1e-3
    antS = makeStacked(L1s,L2s,W2,h1,h2,ds,Lgs,Wgs,wf,lato_B);
    Rlf = real(impedance(antS, 0.1e9));
    fprintf('mesh %.1f mm: Rin(100 MHz) = %.2f uohm\n', lato_B*1e3, Rlf*1e6);
    if Rlf > Rmin, break; end
end
assert(Rlf > Rmin, 'Nessuna mesh va bene: il dielettrico viene ignorato');

figure; show(antS); title('Step 2 - stacked folded patch')
figure; mesh(antS);

%% 15) |S11|, impedenza e guadagno realizzato in banda
fst = sort([2.0e9:0.05e9:3.2e9, fL, fH]);
Sst = sparameters(antS, fst, Z0);
s11s   = rfparam(Sst,1,1).';     % riga, come fst
s11sdB = 20*log10(abs(s11s));
Zins   = Z0*(1+s11s)./(1-s11s);
Grs = zeros(size(fst));
for k = 1:numel(fst)
    Grs(k) = pattern(antS, fst(k), 0, 90, 'Type','realizedgain');
end

%% 16) Confronto con il simulatore FDTD (stesse misure, con la schiuma)
fref = (2.0:0.05:3.2)*1e9;
s11_45 = [-3.6 -4.8 -6.3 -8.2 -10.6 -13.7 -18.1 -25.3 -34.5 -24.1 -19.8 -17.6 -16.5 ...
    -16.0 -16.0 -16.5 -17.4 -18.0 -17.2 -14.7 -11.8 -9.1 -6.9 -5.1 -3.7]; % eps_r = 4.5
s11_47 = [-4.0 -5.3 -7.0 -9.0 -11.7 -15.1 -19.8 -26.4 -26.7 -22.0 -19.2 -17.8 -17.2 ...
    -17.3 -18.1 -20.0 -23.0 -24.0 -19.1 -14.4 -10.8 -8.1 -6.0 -4.4 -3.2]; % eps_r = 4.7
Gr_45  = [0.95 1.76 2.41 2.89 3.23 3.44 3.55 3.58 3.56 3.49 3.41 3.31 3.20 ...
    3.11 3.02 2.94 2.86 2.78 2.68 2.54 2.32 1.99 1.52 0.89 0.10];
Gr_47  = [1.21 1.98 2.58 3.02 3.31 3.49 3.57 3.58 3.55 3.48 3.39 3.30 3.22 ...
    3.13 3.06 2.99 2.92 2.84 2.72 2.53 2.25 1.84 1.27 0.53 -0.35];

figure; plot(fref/1e9, s11_45,'Color',[0.34 0.71 0.91],'LineWidth',1.5); hold on
plot(fref/1e9, s11_47,'Color',[0 0.45 0.70],'LineWidth',1.5)
plot(fst/1e9, s11sdB,'Color',[0.84 0.37 0],'LineWidth',1.5)
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(-10,':r'); hold off; grid on; ylim([-35 0])
legend('FDTD, \epsilon_r = 4.5','FDTD, \epsilon_r = 4.7','MATLAB, \epsilon_r = 4.7','Location','southeast')
xlabel('f [GHz]'); ylabel('|S_{11}| [dB]'); title('Step 2 - |S_{11}|, MATLAB e FDTD')

figure; plot(fref/1e9, Gr_45,'Color',[0.34 0.71 0.91],'LineWidth',1.5); hold on
plot(fref/1e9, Gr_47,'Color',[0 0.45 0.70],'LineWidth',1.5)
plot(fst/1e9, Grs,'Color',[0.84 0.37 0],'LineWidth',1.5)
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(3,':r'); hold off; grid on
legend('FDTD, \epsilon_r = 4.5','FDTD, \epsilon_r = 4.7','MATLAB, \epsilon_r = 4.7','Location','south')
xlabel('f [GHz]'); ylabel('Guadagno realizzato [dBi]'); title('Step 2 - guadagno realizzato broadside')

%% 17) Verifica delle specifiche
[FBWs, fas, fbs, S11max, Gmedio] = specifiche(fst, s11sdB, Grs, fL, fH, fN);
[FBWr, fa_r, fb_r, S11max_r, Gmedio_r] = specifiche(fref, s11_47, Gr_47, fL, fH, fN);
Fmerito = (FBWs/0.30)*(10^(Gmedio/10)/1.995);
esito = {'NO','SI'};

fprintf('\n=== STEP 2 - stacked folded patch ===\n');
fprintf('                          MATLAB     FDTD 4.7   richiesto\n');
fprintf('|S11| max in banda [dB]   %6.2f     %6.2f     <= -10   %s\n', S11max, S11max_r, esito{1+(S11max<=-10)});
fprintf('Guadagno medio [dBi]      %6.2f     %6.2f     >= 3     %s\n', Gmedio, Gmedio_r, esito{1+(Gmedio>=3)});
fprintf('FBW a -10 dB [%%]          %6.1f     %6.1f     >= 30    %s\n', 100*FBWs, 100*FBWr, esito{1+(FBWs>=0.30)});
fprintf('Banda a -10 dB [GHz]    %.3f-%.3f  %.3f-%.3f\n', fas/1e9, fbs/1e9, fa_r/1e9, fb_r/1e9);
fprintf('Figura di merito F = %.2f (MATLAB)\n', Fmerito);
inB  = fst >= fL-1 & fst <= fH+1;
dS11 = s11sdB(inB) - interp1(fref, s11_47, fst(inB));
dG   = Grs(inB)    - interp1(fref, Gr_47,  fst(inB));
fprintf('Scarto MATLAB-FDTD in banda: |S11| medio %+.1f dB (max %.1f), guadagno max %.2f dB\n', ...
    mean(dS11), max(abs(dS11)), max(abs(dG)));

%% 18) Impedenza, carta di Smith e diagrammi a fN
figure; plot(fst/1e9, real(Zins), fst/1e9, imag(Zins),'LineWidth',1.5); grid on
legend('R_{in}','X_{in}'); xlabel('f [GHz]'); ylabel('Z_{in} [\Omega]')
title('Step 2 - impedenza d''ingresso')

figure; smithplot(Sst); title('Step 2 - carta di Smith')

figure; pattern(antS, fN); title('Guadagno 3D a f_N')
figure; patternElevation(antS, fN, 0);  title('Piano E (phi = 0)')
figure; patternElevation(antS, fN, 90); title('Piano H (phi = 90)')

%% 19) Salvataggio
Step1 = struct('f1',f1,'L1',L1,'W1',W1,'h1',h1,'d1',d1,'epsr1',epsr1, ...
    'tandelta1',tandelta1,'FBW',FBW,'S11min',S11min,'Zin',Zin);
Step2 = struct('L1',L1s,'L2',L2s,'W',W2,'h1',h1,'h2',h2,'d',ds,'Lg',Lgs,'Wg',Wgs, ...
    'f',fst,'S11dB',s11sdB,'Gr',Grs,'S11max',S11max,'Gmedio',Gmedio,'FBW',FBWs);
save('Step1_Step2_StackedPatch.mat','Step1','Step2');
disp('Risultati salvati in Step1_Step2_StackedPatch.mat')

%% ================= FUNZIONI (lasciarle in fondo al file) =================
function ant = makeStacked(L1, L2, W, h1, h2, d, Lg, Wg, wf, edge)
% Le due patch hanno il corto in x = 0 e il bordo aperto in x = L1 e x = L2.
H = h1 + h2;
m = piano(Lg,Wg,L2/2,0) + piano(L1,W,L1/2,h1);          % massa + driven
m = m + piano(L2,W,L2/2,H);                             % parassita
m = m + parete(h1,W,0,h1/2);                            % corto, tratto inferiore
m = m + parete(h2,W,0,h1+h2/2);                         % corto, tratto superiore
aria = shape.Box('Length',Lg,'Width',Wg,'Height',H,'Dielectric','Air');   % aria tutto intorno
[~] = translate(aria,[L2/2 0 H/2]);
tmm4 = shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','TMM4');
[~] = translate(tmm4,[L1/2 0 h1/2]);
ant = customAntenna('Shape', addSubstrate(m, add(aria,tmm4)));
[~] = createFeed(ant, [d 0 0], 1, 'FeedShape', parete(h1,wf,d,h1/2));
[~] = mesh(ant,'MaxEdgeLength',edge);
end

function r = piano(L, W, x, z)
% Piastra orizzontale con centro in (x,0,z)
r = shape.Rectangle('Length',L,'Width',W);
[~] = translate(r,[x 0 z]);
end

function r = parete(h, W, x, z)
% Piastra verticale con centro in (x,0,z)
r = shape.Rectangle('Length',h,'Width',W);
[~] = rotateY(r,90);
[~] = translate(r,[x 0 z]);
end

function [FBW, fa, fb, S11max, Gm] = specifiche(f, s, g, fL, fH, fN)
% Banda a -10 dB attorno a fN, |S11| massimo e guadagno medio in banda
% (la media del guadagno e' fatta in lineare, non in dB)
ff = linspace(f(1), f(end), 2401);
si = interp1(f, s, ff);  gi = interp1(f, g, ff);
[~, i0] = min(abs(ff-fN));
ia = find(si(1:i0) > -10, 1, 'last') + 1;
ib = i0 + find(si(i0:end) > -10, 1, 'first') - 2;
if si(i0) > -10, fa = NaN; fb = NaN; FBW = 0;
else, fa = ff(ia); fb = ff(ib); FBW = (fb-fa)/fN; end
b = ff >= fL & ff <= fH;
S11max = max(si(b));
Gm = 10*log10(mean(10.^(gi(b)/10)));
end
