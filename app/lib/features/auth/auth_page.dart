import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';
import '../sync/sync_manager.dart';
import 'auth_controller.dart';
import 'models/auth_models.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.authController,
    this.syncManager,
  });

  final AuthController authController;
  final OfflineSyncManager? syncManager;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final TextEditingController _apiUrlController;

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _showServerSettings = false;

  @override
  void initState() {
    super.initState();
    _apiUrlController =
        TextEditingController(text: widget.authController.apiBaseUrl);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _apiUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ctrl = widget.authController;
    final ok = _isRegister
        ? await ctrl.register(
            displayName: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await ctrl.login(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (ok && mounted) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isRegister
                ? 'Conta criada com sucesso!'
                : 'Bem-vindo de volta, ${ctrl.user?.displayName ?? ''}!',
          ),
        ),
      );
    }
  }

  Future<void> _saveApiUrl() async {
    final url = _apiUrlController.text.trim();
    if (url.isEmpty) return;
    await widget.authController.setApiBaseUrl(url);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('URL da API atualizada para $url')),
    );
  }

  Future<void> _syncNow() async {
    final sm = widget.syncManager;
    if (sm != null) {
      await sm.syncNow();
    }
    await widget.authController.refreshCloudProfile();
    if (!mounted) return;
    final status = sm?.status;
    final msg = status == SyncStatus.synced
        ? 'Sincronização concluída!'
        : 'Sem conexão com o servidor. Eventos mantidos offline.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.authController;

    return TeclaAmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Conta e Sincronização'),
        ),
        body: ListenableBuilder(
          listenable: ctrl,
          builder: (context, _) {
            return SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (ctrl.isAuthenticated && ctrl.user != null)
                    _buildAuthenticatedView(context, ctrl, ctrl.user!)
                  else
                    _buildAuthFormView(context, ctrl),
                  const SizedBox(height: 14),
                  _buildServerCard(context),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAuthFormView(BuildContext context, AuthController ctrl) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const Center(
          child: TeclaIconBadge(
            icon: Icons.piano,
            color: TeclaColors.cyan,
            size: 56,
            iconSize: 28,
            useGradient: true,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Sua conta TeclaViva',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Salve seu progresso na nuvem e sincronize entre dispositivos.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: TeclaColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),

        // Segmented toggle: Entrar / Criar conta
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: TeclaColors.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: TeclaColors.borderSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SegmentTab(
                  label: 'Entrar',
                  selected: !_isRegister,
                  onTap: () {
                    setState(() => _isRegister = false);
                    ctrl.clearError();
                  },
                ),
              ),
              Expanded(
                child: _SegmentTab(
                  label: 'Criar conta',
                  selected: _isRegister,
                  onTap: () {
                    setState(() => _isRegister = true);
                    ctrl.clearError();
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        TeclaGlassCard(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isRegister) ...[
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) {
                      if (!_isRegister) return null;
                      if (value == null || value.trim().length < 2) {
                        return 'Informe seu nome (mín. 2 caracteres).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty || !v.contains('@') || !v.contains('.')) {
                      return 'Informe um e-mail válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'A senha precisa ter ao menos 6 caracteres.';
                    }
                    return null;
                  },
                ),
                if (ctrl.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: TeclaColors.rose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: TeclaColors.rose.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: TeclaColors.rose,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ctrl.errorMessage!,
                            style: const TextStyle(
                              color: TeclaColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TeclaGradientButton(
                  label: ctrl.isLoading
                      ? 'Aguarde...'
                      : (_isRegister ? 'Criar conta gratuita' : 'Entrar'),
                  icon: ctrl.isLoading
                      ? null
                      : (_isRegister
                          ? Icons.person_add_alt_1_rounded
                          : Icons.login_rounded),
                  onPressed: ctrl.isLoading ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthenticatedView(
    BuildContext context,
    AuthController ctrl,
    AuthUser user,
  ) {
    final theme = Theme.of(context);
    final profile = ctrl.cloudProfile;
    final sm = widget.syncManager;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeclaGlassCard(
          accentColor: TeclaColors.emerald,
          enableGlow: true,
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: TeclaColors.primaryGradient,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    color: Color(0xFF04111E),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      user.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: TeclaColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: TeclaColors.emerald.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color:
                                  TeclaColors.emerald.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Text(
                            'Conectado',
                            style: TextStyle(
                              color: TeclaColors.emerald,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          user.timezone,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: TeclaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        TeclaGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const TeclaIconBadge(
                    icon: Icons.cloud_sync_rounded,
                    color: TeclaColors.cyan,
                    size: 36,
                    iconSize: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Progresso na nuvem',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (sm != null)
                          ListenableBuilder(
                            listenable: sm,
                            builder: (context, _) {
                              return Text(
                                '${sm.pendingCount} pendente(s) • ${sm.syncedCount} sincronizado(s)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: TeclaColors.textSecondary,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (profile != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'XP na nuvem',
                        value: '${profile.totalXp}',
                        color: TeclaColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStat(
                        label: 'Nível',
                        value: '${profile.level}',
                        color: TeclaColors.violet,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStat(
                        label: 'Sequência',
                        value: '${profile.streakDays}d',
                        color: TeclaColors.amber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStat(
                        label: 'Lições',
                        value: '${profile.completedLessonIds.length}',
                        color: TeclaColors.emerald,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              TeclaGradientButton(
                label: 'Sincronizar agora',
                icon: Icons.sync_rounded,
                onPressed: _syncNow,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        OutlinedButton.icon(
          onPressed: () async {
            await ctrl.logout();
            if (!mounted) return;
            HapticFeedback.selectionClick();
          },
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sair da conta'),
        ),
      ],
    );
  }

  Widget _buildServerCard(BuildContext context) {
    final theme = Theme.of(context);
    return TeclaGlassCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _showServerSettings,
          onExpansionChanged: (open) {
            setState(() => _showServerSettings = open);
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const Icon(
            Icons.dns_outlined,
            color: TeclaColors.textSecondary,
            size: 20,
          ),
          title: const Text(
            'Servidor da API',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            widget.authController.apiBaseUrl,
            style: theme.textTheme.labelSmall?.copyWith(
              color: TeclaColors.textMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            TextField(
              controller: _apiUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL base',
                hintText: 'http://192.168.0.x:3000',
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: _saveApiUrl,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Salvar URL'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: selected ? TeclaColors.primaryGradient : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? const Color(0xFF04111E)
                : TeclaColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: TeclaColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
