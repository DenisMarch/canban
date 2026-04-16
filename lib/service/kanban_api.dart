import 'package:dio/dio.dart';
import 'package:canban/models/task.dart';

class KanbanApi {
  final Dio dio = Dio();

  final token = "5c3964b8e3ee4755f2cc0febb851e2f8";

  Options get _opt => Options(headers: {"Authorization": "Bearer $token"});

  Future<List<Task>> fetchTasks() async {
    final res = await dio.post(
      "https://api.dev.kpi-drive.ru/_api/indicators/get_mo_indicators",
      data: FormData.fromMap({
        "period_start": "2026-04-01",
        "period_end": "2026-04-30",
        "period_key": "month",
        "requested_mo_id": 42,
        "behaviour_key": "task,kpi_task",
        "with_result": false,
        "response_fields": "name,indicator_to_mo_id,parent_id,order",
        "auth_user_id": 40,
      }),
      options: _opt,
    );

    final raw = res.data;
    final rows = raw['DATA']?['rows'];

    if (rows == null || rows is! List) return [];

    return rows.map((e) => Task.fromJson(e)).toList();
  }

  Future<void> save(int id, String field, dynamic value) async {
    await dio.post(
      "https://api.dev.kpi-drive.ru/_api/indicators/save_indicator_instance_field",
      data: FormData.fromMap({
        "period_start": "2026-04-01",
        "period_end": "2026-04-30",
        "period_key": "month",
        "indicator_to_mo_id": id,
        "field_name": field,
        "field_value": value,
        "auth_user_id": 40,
      }),
      options: _opt,
    );
  }
}
