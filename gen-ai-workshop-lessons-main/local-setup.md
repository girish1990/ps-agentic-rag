## Setting up local VSCode

1. Install VSCode from [https://code.visualstudio.com/download](https://code.visualstudio.com/download)
2. Install miniconda from [https://www.anaconda.com/download/success](https://code.visualstudio.com/download)
3. Run below commands
   1. `conda init`
   2. restart terminal
   3. `conda create --name myenv python=3.11`
   4. OR, if you want with exact version of pip packages and conda packages use the command: `conda env create -f conda-environment.yml`
   5. `conda activate`
4. Open the first lesson [lesson_1.ipynb](lesson_1.ipynb)
5. IDE will ask you for environment, select the `myenv` environment.
6. Ensure you install any plug-in that the IDE prompt you to do
