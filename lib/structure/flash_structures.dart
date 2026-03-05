import 'package:ap_diagnostic/enum/flashIndexTypes.dart';
import 'package:ap_diagnostic/enum/seedkeyIndexType.dart';
import 'package:ap_diagnostic/structure/sectorData_structure.dart';

/// Maps to APDiagnostic.Structures.flashconfig
class FlashConfig {
  FlashIndexType flashIndex;
  int diagMode;
  int sendSeedByte;
  int seedKeyNumBytes;
  SeedKeyIndexType seedKeyIndex;
  String addrDataFormat;
  int sectorFrameTransferLen;
  int sepTime;
  EraseSectorEnum eraseSector;
  ChecksumSectorEnum checksumSector;
  String? flashStatus;

  FlashConfig({
    required this.flashIndex,
    required this.diagMode,
    required this.sendSeedByte,
    required this.seedKeyNumBytes,
    required this.seedKeyIndex,
    required this.addrDataFormat,
    required this.sectorFrameTransferLen,
    required this.sepTime,
    required this.eraseSector,
    required this.checksumSector,
    this.flashStatus,
  });
}

