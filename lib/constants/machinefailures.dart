class MachineFailures {
  static const Map<String, List<String>> machineFailureTypes = {
    'SW2': [
      'AJUSTE BACKPLATE',
      'AJUSTE DE FIBRA',
      'AJUSTE DE PIN',
      'AJUSTE DE SENSOR',
      'AJUSTE ETIQUETA FRONTAL',
      'AJUSTE ETIQUETA TRASERA',
      'REGULACION DE PRESION',
    ],
    'RFID': [
      'AJUSTE BACKPLATE',
      'AJUSTE CAUTÍN',
      'AJUSTE ETIQUETA FRONTAL',
      'FALLA ETIQUETADORA',
      'PIN MAL COLOCADO',
    ],
    'XTR1': [
      'AJUSTE DE FIBRA',
      'AJUSTE DE SOLDADORA',
      'AJUSTE ETIQUETA FRONTAL',
    ],
    'XTR2': [
      'AJUSTE DE FIBRA',
      'AJUSTE DE SOLDADORA',
      'AJUSTE ETIQUETA FRONTAL',
      'FALLA EN PISTON',
    ],
    'OTAS1': [
      'FALLA MECANICA',
    ],
    'OTAS2': [
      'AJUSTE DE SENSOR',
      'COATING',
      'FALLA MECANICA',
    ],
    'SAM1': [
      'AJUSTE DE BOWL FEEDER',
    ],
    'SAM2': [
      'EPOXICO MAL COLOCADO',
      'FALLA CKD',
    ],
    'WM': [
      'ROBOT 1 AJUSTE DE POSICION',
    ],
    'PLUS': [
      'AJUSTE DE ETIQUETA DE PUNTO',
      'FALLA DE TEMPERATURA',
    ],
    'SHOCKDOT': [
      'AJUSTE ETIQUETA FRONTAL',
      'FALLA ESTACION PAPEL',
      'TRABAJO EN MICROLAB',
    ],
  };

  static List<String> getFailureTypesForMachine(String machineId) {
    return machineFailureTypes[machineId.toUpperCase()] ?? [];
  }

  static List<String> getAllMachines() {
    return machineFailureTypes.keys.toList();
  }
}