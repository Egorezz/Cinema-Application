import 'package:cinema_app/features/auth/domain/entities/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

extension AuthUserMapper on sb.User {
  AuthUser toEntity() => AuthUser(id: id, email: email);
}
