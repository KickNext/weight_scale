import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:weight_scale/core/result.dart';
import 'package:weight_scale/protocol.dart';
import 'package:weight_scale/weight_scale_device.dart';
import 'package:weight_scale/weight_scale_manager.dart';

class WeightScaleApp extends StatefulWidget {
  const WeightScaleApp({super.key});

  @override
  WeightScaleAppState createState() => WeightScaleAppState();
}

class WeightScaleAppState extends State<WeightScaleApp> {
  final WeightScaleManager _weightScaleManager = WeightScaleManager();
  List<WeightScaleDevice> _devices = [];
  ScaleData? _data;
  String? _errorBanner;
  StreamSubscription<ScaleData>? _dataSubscription;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();

    // Set up error callback for WeightScaleManager
    _weightScaleManager.setErrorCallback((error, stackTrace) {
      _showError('Connection error: ${error.toString()}');
    });

    // Only try to get devices on Android
    if (_isAndroid) {
      _getDevices();
    }
  }

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  String get _platformMessage {
    if (kIsWeb) {
      return 'Web platform is not supported. This plugin requires Android with USB host support.';
    } else if (Platform.isAndroid) {
      return 'Android platform detected. USB scales supported.';
    } else if (Platform.isIOS) {
      return 'iOS platform is not supported. iOS does not support USB host mode without MFi accessories.';
    } else if (Platform.isWindows) {
      return 'Windows platform is not supported in this version.';
    } else if (Platform.isMacOS) {
      return 'macOS platform is not supported in this version.';
    } else if (Platform.isLinux) {
      return 'Linux platform is not supported in this version.';
    } else {
      return 'Unknown platform. Only Android is supported.';
    }
  }

  Future<void> _getDevices() async {
    if (!_isAndroid) return;

    final result = await _weightScaleManager.getAvailableDevices();
    result.fold(
      (devices) {
        if (!mounted) return;
        setState(() {
          _devices = devices;
        });
      },
      (failure) {
        _showError('Failed to get devices: ${failure.message}');
      },
    );
  }

  Future<void> _connect(WeightScaleDevice device) async {
    final result = await _weightScaleManager.connect(device);
    result.fold(
      (_) {
        // Connection successful, set up data stream
        _dataSubscription?.cancel();
        _dataSubscription = _weightScaleManager.dataStream?.listen(
          (data) {
            if (!mounted) return;
            setState(() {
              _data = data;
            });
          },
          onError: (error, stackTrace) {
            _showError('Data stream error: ${error.toString()}');
          },
        );
        if (mounted) setState(() {});
      },
      (failure) {
        _showError('Failed to connect: ${failure.message}');
      },
    );
  }

  Future<void> _disconnect() async {
    final result = await _weightScaleManager.disconnect();
    result.fold(
      (_) {
        // Disconnect successful
        _dataSubscription?.cancel();
        _dataSubscription = null;
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          setState(() {
            _data = null;
          });
        });
      },
      (failure) {
        _showError('Failed to disconnect: ${failure.message}');
        // Still cleanup local state even if disconnect failed
        _dataSubscription?.cancel();
        _dataSubscription = null;
        if (!mounted) return;
        setState(() {
          _data = null;
        });
      },
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    _bannerTimer?.cancel();
    setState(() => _errorBanner = 'Error: $message');
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _errorBanner = null);
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _weightScaleManager.disconnect();
    _dataSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF1565C0),
      title: 'Weight Scale Example',
      textStyle: const TextStyle(
        color: Color(0xFF1A1A1A),
        fontSize: 16,
        decoration: TextDecoration.none,
      ),
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) =>
            builder(context),
      ),
      home: ColoredBox(
        color: const Color(0xFFF7F7F7),
        child: SafeArea(
          child: Column(
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Color(0xFF1565C0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Weight Scale Example',
                          style: TextStyle(
                            color: Color(0xFFFFFFFF),
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                      if (_isAndroid)
                        GestureDetector(
                          onTap: _getDevices,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFFFF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Text(
                                'Find devices',
                                style: TextStyle(
                                  color: Color(0xFF1565C0),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_errorBanner != null)
                DecoratedBox(
                  decoration: const BoxDecoration(color: Color(0xFFB71C1C)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _errorBanner!,
                            style: const TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 14,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: !_isAndroid
                      ? Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                '!',
                                style: TextStyle(
                                  fontSize: 56,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFFF9800),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Platform Not Supported',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A1A1A),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _platformMessage,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF333333),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                'This plugin requires Android with USB host support to communicate with commercial weight scales.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF666666),
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Row(
                          children: [
                            SizedBox(
                              width: MediaQuery.sizeOf(context).width / 3,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    right: BorderSide(color: Color(0xFF000000)),
                                  ),
                                ),
                                child: _devices.isEmpty
                                    ? const Center(
                                        child: Text('No devices found'),
                                      )
                                    : ListView(
                                        children: _devices.map((device) {
                                          final isConnected =
                                              _weightScaleManager
                                                          .connectedDevice
                                                          ?.deviceName ==
                                                      device.deviceName &&
                                                  (_weightScaleManager
                                                          .connectedDevice
                                                          ?.isConnected ??
                                                      false);
                                          return GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: isConnected
                                                ? _disconnect
                                                : () => _connect(device),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          device.deviceName,
                                                          style:
                                                              const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                        Text(
                                                          '${device.productID}:${device.vendorID}',
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 13,
                                                            color: Color(
                                                              0xFF666666,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (isConnected)
                                                    const Text(
                                                      '✓',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Color(
                                                          0xFF2E7D32,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                              ),
                            ),
                            Expanded(
                              child: _data == null
                                  ? const Center(
                                      child: Text('No data received'),
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Status: ${_data?.status.toString().split('.').last}',
                                          style: const TextStyle(fontSize: 36),
                                        ),
                                        Text(
                                          '${double.parse(_data?.weight ?? '0').toString()} ${_data?.weightUnits}',
                                          style: const TextStyle(
                                            fontSize: 100,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Tare: ${_data?.status2.toString().split('.').last}',
                                          style: const TextStyle(fontSize: 36),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() => runApp(const WeightScaleApp());
