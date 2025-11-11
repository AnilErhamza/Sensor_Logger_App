import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(SensorLoggerApp());
}

class SensorLoggerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: SensorLoggerScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SensorLoggerScreen extends StatefulWidget {
  @override
  _SensorLoggerScreenState createState() => _SensorLoggerScreenState();
}

class _SensorLoggerScreenState extends State<SensorLoggerScreen> {
  bool isRecording = false;
  List<String> dataLog = [];
  StreamSubscription? accelSub;
  StreamSubscription? gyroSub;
  StreamSubscription? magSub;
  List<double> lastAccel = [0, 0, 0];
  List<double> lastGyro = [0, 0, 0];
  List<double> lastMag = [0, 0, 0];
  Timer? timer;

  @override
  void initState() {
    super.initState();
    requestPermission();
    accelSub = accelerometerEventStream().listen((event) {
      lastAccel = [event.x, event.y, event.z];
    });
    gyroSub = gyroscopeEventStream().listen((event) {
      lastGyro = [event.x, event.y, event.z];
    });
    magSub = magnetometerEventStream().listen((event) {
      lastMag = [event.x, event.y, event.z];
    });
  }

  Future<void> requestPermission() async {
    await Permission.storage.request();
  }
  int? recordingStartTime;
  void startLogging() {
    dataLog.clear();
    dataLog.add("timestamp,type,x,y,z");

    timer = Timer.periodic(Duration(milliseconds: 20), (_) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      recordingStartTime ??= timestamp;

      final timestampSec = ((timestamp - recordingStartTime!) / 1000).toStringAsFixed(6);
      dataLog.add("$timestampSec,ACC,${lastAccel[0]},${lastAccel[1]},${lastAccel[2]}");
      dataLog.add("$timestampSec,GYRO,${lastGyro[0]},${lastGyro[1]},${lastGyro[2]}");
      dataLog.add("$timestampSec,MAG,${lastMag[0]},${lastMag[1]},${lastMag[2]}");
    });
  }

  Future<void> stopLogging() async {
    timer?.cancel();

    final directory = await getExternalStorageDirectory();
    final file = File('${directory!.path}/sensor_data.csv');
    await file.writeAsString(dataLog.join('\n'));

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Data saved to ${file.path}'),
    ));
  }

  @override
  void dispose() {
    accelSub?.cancel();
    gyroSub?.cancel();
    magSub?.cancel();
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Sensor Logger")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: isRecording
                  ? null
                  : () {
                      setState(() {
                        isRecording = true;
                      });
                      startLogging();
                    },
              child: Text("Start Recording"),
            ),
            ElevatedButton(
              onPressed: isRecording
                  ? () {
                      setState(() {
                        isRecording = false;
                      });
                      stopLogging();
                    }
                  : null,
              child: Text("Stop and Save"),
            ),
          ],
        ),
      ),
    );
  }
}