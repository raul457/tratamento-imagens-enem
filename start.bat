@echo off
:: Garante que a janela nunca fecha automaticamente
if not "%_STARTED%"=="1" (
    set "_STARTED=1"
    cmd /k "%~f0"
    exit
)

title Pipeline - Tratamento de Imagens ENEM (PDS)
set "BASE=C:\tratamento-imagens-enem\tratamento-imagens-enem"
set "PYTHON3=%BASE%\venv\Scripts\python.exe"

:: Passos 1-4 rodam todos do mesmo diretorio para o encadeamento funcionar
set "DIR_CHAIN=%BASE%\1Passo-ConverterPDF2PNG"


:: ============================================================
::  SETUP: PYTHON + VENV + DEPENDENCIAS + POPPLER
:: ============================================================
color 0A
echo.
echo  ========================================================
echo   PIPELINE - TRATAMENTO DE IMAGENS ENEM (PDS)
echo  ========================================================
echo.
echo  [1/4] Verificando Python...
python --version >nul 2>&1
if errorlevel 1 (
    color 0C
    echo  ERRO: Python nao encontrado. Instale em python.org
    echo  e marque "Add Python to PATH".
    pause & goto :eof
)
for /f "tokens=*" %%v in ('python --version 2^>^&1') do echo   OK: %%v

echo.
echo  [2/4] Ativando venv...
if not exist "%BASE%\venv\Scripts\activate.bat" (
    echo   Criando venv...
    python -m venv "%BASE%\venv"
    if errorlevel 1 ( color 0C & echo  ERRO ao criar venv. & pause & goto :eof )
)
call "%BASE%\venv\Scripts\activate.bat"
echo   OK: venv ativo

echo.
echo  [3/4] Instalando dependencias (pillow, pdf2image)...
pip install -r "%BASE%\requirements.txt"
if errorlevel 1 ( color 0C & echo  ERRO ao instalar dependencias. & pause & goto :eof )
echo   OK: dependencias instaladas

echo.
echo  [4/4] Verificando Poppler (necessario para PDF-^>PNG)...
where pdftoppm >nul 2>&1
if not errorlevel 1 goto :poppler_ok
echo   Tentando instalar via winget...
winget install --id poppler --silent --accept-package-agreements --accept-source-agreements >nul 2>&1
where pdftoppm >nul 2>&1
if not errorlevel 1 goto :poppler_ok
color 0E
echo.
echo  AVISO: Poppler nao instalado automaticamente.
echo  O Passo 1 (PDF para PNG) NAO vai funcionar sem ele.
echo  Instale manualmente:
echo    1. Pesquise "poppler windows oschwartz" no Google
echo    2. Baixe o .zip da ultima Release
echo    3. Extraia em C:\poppler
echo    4. Adicione C:\poppler\Library\bin ao PATH do Windows
echo    5. Reinicie e rode este script de novo
echo.
echo  Pressione ENTER para continuar mesmo sem Poppler...
pause >nul
color 0A
:poppler_ok

setx PYTHON3 "%BASE%\venv\Scripts\python.exe" >nul 2>&1
echo.
echo  ========================================================
echo   Ambiente pronto!  PYTHON3 = %PYTHON3%
echo  ========================================================
echo.
pause
cls


:: ============================================================
::  PASSO 1 - Converter PDF para PNG
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 1 / 11 -- Converter PDF para PNG
echo   Script: divisao.py
echo  --------------------------------------------------------
echo   Le:   enem2024.pdf  (deve estar na pasta do Passo 1)
echo   Cria: imagens\pagina_enem_1.png, pagina_enem_2.png ...
echo   Dep:  pdf2image + Poppler
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\1Passo-ConverterPDF2PNG\divisao.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando divisao.py ...
cd /d "%DIR_CHAIN%"
python divisao.py
if errorlevel 1 (
    color 0C
    echo.
    echo  ERRO no Passo 1. Veja a mensagem acima.
    echo  Verifique se enem2024.pdf esta em:
    echo    %DIR_CHAIN%\
    color 0B
)
echo.
echo  Passo 1 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 2 - Remover Bordas das Paginas Inteiras
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 2 / 11 -- Remover Bordas das Paginas Inteiras
echo   Script: remover-bordas.py
echo  --------------------------------------------------------
echo   Le:   imagens\  (saida do Passo 1)
echo   Cria: recortadas\
echo   Corte: 276px esq/dir  390px topo  280px base
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\2Passo-RemoverBordasPaginasInteiras\remover-bordas.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando remover-bordas.py ...
cd /d "%DIR_CHAIN%"
python "%BASE%\2Passo-RemoverBordasPaginasInteiras\remover-bordas.py"
if errorlevel 1 ( color 0C & echo  ERRO no Passo 2. & color 0B )
echo.
echo  Passo 2 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 3 - Dividir Paginas ao Meio
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 3 / 11 -- Dividir Paginas ao Meio
echo   Script: cortar-meio.py
echo  --------------------------------------------------------
echo   Le:   recortadas\  (saida do Passo 2)
echo   Cria: divididas-com-bordas-do-meio\
echo   Gera sufixos _esquerda.png e _direita.png
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\3Passo-DividirAoMeioPaginasSemBordas\cortar-meio.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando cortar-meio.py ...
cd /d "%DIR_CHAIN%"
python "%BASE%\3Passo-DividirAoMeioPaginasSemBordas\cortar-meio.py"
if errorlevel 1 ( color 0C & echo  ERRO no Passo 3. & color 0B )
echo.
echo  Passo 3 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 4 - Remover Bordas Centrais das Metades
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 4 / 11 -- Remover Bordas Centrais das Metades
echo   Script: remover-bordas-metades.py
echo  --------------------------------------------------------
echo   Le:   divididas-com-bordas-do-meio\  (saida do Passo 3)
echo   Cria: divididas-sem-bordas-do-meio\
echo   Corte: 25px da borda central de cada metade
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\4Passo-RemoverBordasCentraisDasMetades\remover-bordas-metades.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando remover-bordas-metades.py ...
cd /d "%DIR_CHAIN%"
python "%BASE%\4Passo-RemoverBordasCentraisDasMetades\remover-bordas-metades.py"
if errorlevel 1 ( color 0C & echo  ERRO no Passo 4. & color 0B )
echo.
echo  Passo 4 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 5 - Separar Paginas por Tipo de Layout (MANUAL)
:: ============================================================
color 0E
echo.
echo  --------------------------------------------------------
echo   PASSO 5 / 11 -- Separar Paginas por Tipo de Layout
echo   *** ETAPA MANUAL -- sem execucao automatica ***
echo  --------------------------------------------------------
echo.
type "%BASE%\5Passo-Separar-Paginas2a14-Pagina15-Paginas16a18-Pagina19-Paginas20a27-Pagina28-Paginas29a31\instrucao-5passo.md"
echo.
echo  --------------------------------------------------------
echo   O que fazer agora (manualmente):
echo     A saida do Passo 4 esta em:
echo       %DIR_CHAIN%\divididas-sem-bordas-do-meio\
echo     Copie as imagens para as subpastas corretas dentro de:
echo       %BASE%\5Passo-Separar-...\
echo     Paginas 15, 19 e 28 sao inteiras (sem colunas).
echo  --------------------------------------------------------
echo.
set /p "OK=  Etapa manual concluida? Pressione ENTER para continuar: "
cls


:: ============================================================
::  PASSO 6 - Concatenar Verticalmente
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 6 / 11 -- Concatenar Imagens Verticalmente
echo   Script: concatenar-verticalmente.py
echo  --------------------------------------------------------
echo   Le:   paginas-29a31\  (pasta dentro do Passo 6)
echo   Cria: 29a31\todas_juntas.png
echo   NOTA: edite as linhas 13-14 do script para outras faixas
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\6Passo-ConcatenarVerticalmente\concatenar-verticalmente.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando concatenar-verticalmente.py ...
cd /d "%BASE%\6Passo-ConcatenarVerticalmente"
python concatenar-verticalmente.py
if errorlevel 1 ( color 0C & echo  ERRO no Passo 6. & color 0B )
echo.
echo  Passo 6 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 7 - Dividir pela Faixa Azul
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 7 / 11 -- Dividir Imagens pela Faixa Azul
echo   Script: dividir-questoes.py
echo  --------------------------------------------------------
echo   Le:   29a31.png  (imagem concatenada do Passo 6)
echo   Cria: questoes-paginas-29a31\parte_001.png ...
echo   Detecta faixa RGB (64,193,243) e corta antes dela
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\7Passo-DividirPelaFaixaAzul\dividir-questoes.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando dividir-questoes.py ...
cd /d "%BASE%\7Passo-DividirPelaFaixaAzul"
python dividir-questoes.py
if errorlevel 1 ( color 0C & echo  ERRO no Passo 7. & color 0B )
echo.
echo  Passo 7 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 8 - Renomear Arquivos
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 8 / 11 -- Renomear Arquivos pelo Numero da Questao
echo   Scripts: renomear-2a14.py e renomear-outras.py
echo  --------------------------------------------------------
echo   renomear-2a14.py  -> questoes-paginas-2a14\
echo   renomear-outras.py -> questoes-paginas-29a31\
echo   Dep:  os (biblioteca padrao)
echo  --------------------------------------------------------
echo.
echo  [CODIGO -- renomear-2a14.py]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\8Passo-TratarNomes\renomear-2a14.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
echo  [CODIGO -- renomear-outras.py]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\8Passo-TratarNomes\renomear-outras.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu os dois arquivos? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando renomear-2a14.py ...
cd /d "%BASE%\8Passo-TratarNomes"
python renomear-2a14.py
if errorlevel 1 ( color 0C & echo  ERRO em renomear-2a14.py. & color 0B )
echo.
echo  Executando renomear-outras.py ...
python renomear-outras.py
if errorlevel 1 ( color 0C & echo  ERRO em renomear-outras.py. & color 0B )
echo.
echo  Passo 8 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 9 - Juntar Questoes (MANUAL)
:: ============================================================
color 0E
echo.
echo  --------------------------------------------------------
echo   PASSO 9 / 11 -- Juntar Todas as Questoes
echo   *** ETAPA MANUAL -- sem execucao automatica ***
echo  --------------------------------------------------------
echo.
type "%BASE%\9Passo-JuntarQuestoes\instrucao-9passo.md"
echo.
echo  --------------------------------------------------------
echo   Consolidar todos os arquivos questao-*.png das pastas
echo   anteriores em uma unica pasta final.
echo  --------------------------------------------------------
echo.
set /p "OK=  Etapa manual concluida? Pressione ENTER para continuar: "
cls


:: ============================================================
::  PASSO 10 - Recortar Excessos Inferiores
:: ============================================================
color 0B
echo.
echo  --------------------------------------------------------
echo   PASSO 10 / 11 -- Recortar Qualquer Excesso Inferior
echo   Script: recorta-excessos.py
echo  --------------------------------------------------------
echo   Le:   pasta com questoes do Passo 9
echo   Cria: questoes processadas sem borda de rodape
echo   Detecta padrao: 4px azul + 4px branco + 4px azul
echo   Dep:  Pillow
echo  --------------------------------------------------------
echo.
echo  [CODIGO]
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
type "%BASE%\10Passo-RecortarQualquerExcessoInferior\recorta-excessos.py"
echo.
echo  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
echo.
set /p "OK=  Leu o codigo? Pressione ENTER para EXECUTAR: "
echo.
echo  Executando recorta-excessos.py ...
cd /d "%BASE%\10Passo-RecortarQualquerExcessoInferior"
python recorta-excessos.py
if errorlevel 1 ( color 0C & echo  ERRO no Passo 10. & color 0B )
echo.
echo  Passo 10 finalizado. Pressione ENTER para continuar.
pause >nul
cls


:: ============================================================
::  PASSO 11 - Tratamento Manual Final
:: ============================================================
color 0E
echo.
echo  --------------------------------------------------------
echo   PASSO 11 / 11 -- Tratamento Manual Final
echo   *** ETAPA MANUAL -- sem execucao automatica ***
echo  --------------------------------------------------------
echo.
type "%BASE%\11Passo - TratarManualmente\instrucao-11passo.md"
echo.
echo  --------------------------------------------------------
echo   Revisar e corrigir manualmente os casos que escaparam
echo   do processamento automatico.
echo   Resultado esperado: 90 imagens questao-1 a questao-90
echo  --------------------------------------------------------
echo.
set /p "OK=  Etapa manual concluida? Pressione ENTER para continuar: "
cls


:: ============================================================
::  PIPELINE CONCLUIDO
:: ============================================================
color 0A
echo.
echo  ========================================================
echo   PIPELINE COMPLETO!
echo  ========================================================
echo.
echo   1.  PDF  -- PNG (300 DPI)               [executado]
echo   2.  Remover bordas externas             [executado]
echo   3.  Dividir paginas ao meio             [executado]
echo   4.  Remover bordas centrais             [executado]
echo   5.  Separar por layout                  [manual]
echo   6.  Concatenar verticalmente            [executado]
echo   7.  Dividir pela faixa azul             [executado]
echo   8.  Renomear questoes                   [executado]
echo   9.  Consolidar questoes                 [manual]
echo   10. Recortar excessos de rodape         [executado]
echo   11. Revisao final                       [manual]
echo.
echo   Resultado: 90 imagens PNG das questoes do ENEM 2024
echo  ========================================================
echo.
pause
color 07
