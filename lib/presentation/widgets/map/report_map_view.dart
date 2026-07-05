import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/report_model.dart';

/// Controller peta netral-backend: dipakai layar untuk menggerakkan kamera
/// (mis. tombol "lokasi saya") tanpa peduli backend-nya Google Maps atau OSM.
class ReportMapController {
  _ReportMapViewState? _state;

  void _bind(_ReportMapViewState state) => _state = state;
  void _unbind(_ReportMapViewState state) {
    if (identical(_state, state)) _state = null;
  }

  Future<void> moveTo(LatLng target, {double zoom = 16}) async {
    await _state?._moveTo(target, zoom);
  }

  void dispose() => _state = null;
}

/// Peta laporan.
///
/// **Hybrid**: memakai Google Maps saat `GOOGLE_MAPS_API_KEY` tersedia
/// (lihat [AppConfig.isGoogleMapsConfigured]), selain itu jatuh ke
/// flutter_map + OpenStreetMap agar aplikasi tetap jalan tanpa API key.
class ReportMapView extends StatefulWidget {
  const ReportMapView({
    super.key,
    required this.reports,
    this.onTapReport,
    this.selectedId,
    this.heatmap = false,
    this.center,
    this.zoom = 14,
    this.interactive = true,
    this.controller,
    this.userLocation,
  });

  final List<Report> reports;
  final ValueChanged<Report>? onTapReport;
  final String? selectedId;

  /// Controller opsional agar layar bisa menggerakkan kamera
  /// (mis. tombol "lokasi saya").
  final ReportMapController? controller;

  /// Posisi user saat ini (marker biru), jika sudah dideteksi.
  final LatLng? userLocation;

  /// Mode heatmap: lingkaran kepadatan alih-alih pin.
  final bool heatmap;
  final LatLng? center;
  final double zoom;
  final bool interactive;

  @override
  State<ReportMapView> createState() => _ReportMapViewState();
}

class _ReportMapViewState extends State<ReportMapView> {
  // Backend OSM.
  final MapController _osmController = MapController();
  // Backend Google Maps.
  gmap.GoogleMapController? _googleController;

  bool get _useGoogle => AppConfig.isGoogleMapsConfigured;

  LatLng get _initialCenter =>
      widget.center ??
      (widget.reports.isNotEmpty
          ? LatLng(widget.reports.first.latitude, widget.reports.first.longitude)
          : const LatLng(
              AppConstants.defaultLatitude,
              AppConstants.defaultLongitude,
            ));

  @override
  void initState() {
    super.initState();
    widget.controller?._bind(this);
  }

  @override
  void didUpdateWidget(covariant ReportMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._unbind(this);
      widget.controller?._bind(this);
    }
    // Ikuti perubahan center (mis. "deteksi ulang" lokasi) di backend Google;
    // flutter_map juga hanya memakai initialCenter sekali, jadi cukup di sini.
    final newCenter = widget.center;
    if (_useGoogle &&
        newCenter != null &&
        newCenter != oldWidget.center &&
        _googleController != null) {
      _googleController!.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(
          gmap.LatLng(newCenter.latitude, newCenter.longitude),
          widget.zoom,
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.controller?._unbind(this);
    _osmController.dispose();
    _googleController?.dispose();
    super.dispose();
  }

  Future<void> _moveTo(LatLng target, double zoom) async {
    if (_useGoogle) {
      await _googleController?.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(
          gmap.LatLng(target.latitude, target.longitude),
          zoom,
        ),
      );
    } else {
      _osmController.move(target, zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _useGoogle ? _buildGoogle() : _buildOsm();
  }

  // ─── Backend Google Maps ──────────────────────────────────────
  Widget _buildGoogle() {
    final markers = <gmap.Marker>{};
    final circles = <gmap.Circle>{};

    if (widget.heatmap) {
      for (final report in widget.reports) {
        final color = report.urgency.color;
        circles.add(
          gmap.Circle(
            circleId: gmap.CircleId(report.id),
            center: gmap.LatLng(report.latitude, report.longitude),
            radius: report.urgency == Urgency.high ? 120 : 90, // meter
            fillColor: color.withValues(alpha: .3),
            strokeColor: color.withValues(alpha: .55),
            strokeWidth: 2,
          ),
        );
      }
    } else {
      for (final report in widget.reports) {
        markers.add(
          gmap.Marker(
            markerId: gmap.MarkerId(report.id),
            position: gmap.LatLng(report.latitude, report.longitude),
            icon: gmap.BitmapDescriptor.defaultMarkerWithHue(_hueFor(report)),
            consumeTapEvents: widget.onTapReport != null,
            onTap: widget.onTapReport == null
                ? null
                : () => widget.onTapReport!(report),
          ),
        );
      }
    }

    if (widget.userLocation != null) {
      markers.add(
        gmap.Marker(
          markerId: const gmap.MarkerId('__user__'),
          position: gmap.LatLng(
            widget.userLocation!.latitude,
            widget.userLocation!.longitude,
          ),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(
            gmap.BitmapDescriptor.hueCyan,
          ),
          zIndexInt: 999,
        ),
      );
    }

    return gmap.GoogleMap(
      initialCameraPosition: gmap.CameraPosition(
        target: gmap.LatLng(_initialCenter.latitude, _initialCenter.longitude),
        zoom: widget.zoom,
      ),
      markers: markers,
      circles: circles,
      onMapCreated: (controller) => _googleController = controller,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: widget.interactive,
      zoomGesturesEnabled: widget.interactive,
      scrollGesturesEnabled: widget.interactive,
      rotateGesturesEnabled: widget.interactive,
      tiltGesturesEnabled: widget.interactive,
    );
  }

  double _hueFor(Report report) => switch (report.status) {
    ReportStatus.done => gmap.BitmapDescriptor.hueGreen,
    ReportStatus.newReport => gmap.BitmapDescriptor.hueRed,
    ReportStatus.blocked => gmap.BitmapDescriptor.hueRed,
    ReportStatus.inProgress => gmap.BitmapDescriptor.hueOrange,
    ReportStatus.pendingReview => gmap.BitmapDescriptor.hueViolet,
    _ => gmap.BitmapDescriptor.hueAzure,
  };

  // ─── Backend OSM (fallback tanpa API key) ─────────────────────
  Widget _buildOsm() {
    return FlutterMap(
      mapController: _osmController,
      options: MapOptions(
        initialCenter: _initialCenter,
        initialZoom: widget.zoom,
        interactionOptions: InteractionOptions(
          flags: widget.interactive
              ? InteractiveFlag.all
              : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.laporinaja.app',
        ),
        if (widget.heatmap)
          CircleLayer(
            circles: [
              for (final report in widget.reports)
                CircleMarker(
                  point: LatLng(report.latitude, report.longitude),
                  radius: report.urgency == Urgency.high ? 42 : 30,
                  useRadiusInMeter: false,
                  color: report.urgency.color.withValues(alpha: .3),
                  borderColor: report.urgency.color.withValues(alpha: .55),
                  borderStrokeWidth: 1.5,
                ),
            ],
          )
        else
          MarkerLayer(
            markers: [
              for (final report in widget.reports)
                Marker(
                  point: LatLng(report.latitude, report.longitude),
                  width: report.id == widget.selectedId ? 42 : 32,
                  height: report.id == widget.selectedId ? 42 : 32,
                  child: _ReportPin(
                    report: report,
                    selected: report.id == widget.selectedId,
                    onTap: widget.onTapReport == null
                        ? null
                        : () => widget.onTapReport!(report),
                  ),
                ),
            ],
          ),
        if (widget.userLocation != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.userLocation!,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E7BC0),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _ReportPin extends StatelessWidget {
  const _ReportPin({required this.report, this.selected = false, this.onTap});

  final Report report;
  final bool selected;
  final VoidCallback? onTap;

  Color get _pinColor => switch (report.status) {
    ReportStatus.done => AppColors.primary,
    ReportStatus.newReport => AppColors.danger,
    ReportStatus.blocked => AppColors.danger,
    ReportStatus.inProgress => AppColors.warning,
    ReportStatus.pendingReview => AppColors.purple,
    _ => AppColors.info,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _pinColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: selected ? 3.5 : 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: selected ? .3 : .18),
              blurRadius: selected ? 18 : 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(
          report.status == ReportStatus.done
              ? Icons.check
              : report.category.icon,
          size: selected ? 17 : 14,
          color: Colors.white,
        ),
      ),
    );
  }
}
