clc
clear
T=readmatrix("hareket_5_25cm.csv");
t=(T(:,1) - T(1,1))/1000;
V=T(:,2)*5/1023;
plot(t, V, 'LineWidth', 1.5);
xlabel("Zaman(s)");
ylabel("Voltaj(V)")
title("Sinyal")
grid on;