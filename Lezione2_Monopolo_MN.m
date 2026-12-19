% Definisco le variabili di progetto
c0=physconst('lightspeed');
f0=1e9;
lambda0=c0/f0;
f=700e6:10e6:1200e6;

%% Inizializzo il monopolo
m=monopole();
m.Height=lambda0/4;
m.Width=lambda0/20;
m.GroundPlaneLength=0.3;
m.GroundPlaneWidth=0.3;
m.Conductor=metal('Copper');
show(m)

%% Imposto la mesh 
meshconfig(m,'manual');
mesh(m,'MaxEdgeLength',lambda0/20);

%% Calcolo l'impedenza
Z=impedance(m,f);

figure()
plot(f,real(Z))
hold on
plot(f,imag(Z))

%% Visualizzo i parametri S
S=sparameters(m,f);

figure()
subplot(1,2,1)
rfplot(S)
subplot(1,2,2)
smithplot(S,'LineWidth',2,Color='r')

%% Realizzo un monopolo largo
m2=monopole();
m2.Height=lambda0/4;
m2.Width=lambda0/30;
m2.GroundPlaneLength=0.3;
m2.GroundPlaneWidth=0.3;
m2.Conductor=metal('Copper');
meshconfig(m2,'manual');
mesh(m2,'MaxEdgeLength',lambda0/10);
Z2=impedance(m2,f);

S=sparameters(m,f);
S2=sparameters(m2,f);
figure()
rfplot(S)
hold on
rfplot(S2)

%% Aggiungo la rete di adattamento
MN=circuit('MatchingNetwork');
cL=add(MN,[1,2],inductor(1.4e-9));
cC=add(MN,[2,3],capacitor(1.3e-12));
ant=add(MN,[2,3],nport(S));
setports(MN,[1,3],{'in'})
disp(MN)

Smatched=sparameters(MN,f)
rfplot(Smatched)