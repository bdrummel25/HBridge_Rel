# B1505A readouts

Use one folder for each device and one subfolder for each readout.

```
B1505A/
  devices.csv                 board position, serial number, lot, role (hot, cool, control)
  U5/
    R00_2027-01-15/           R00 is the pristine readout
      transfer_25C.csv
      output_25C.csv
      diode_25C.csv
      notes.txt               readout delay, temperature, preconditioning
    R01_2027-02-01/
  U6/
  U7/
  U8/
  CTRL/                       unstressed control device
```

Use the same file names in each readout folder, so that MATLAB can read every readout with one function. Write the readout delay after stress, the readout temperature and the gate preconditioning in `notes.txt`.
