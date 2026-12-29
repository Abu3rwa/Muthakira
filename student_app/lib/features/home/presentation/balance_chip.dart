/// The Manuscript balance chip: a hairline gold pill on the top line. A failed
/// read shows "—" with an inline retry, never a zero.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/screen_state.dart';
import '../../wallet/domain/entities.dart';
import '../../wallet/presentation/wallet_controller.dart';

class BalanceChip extends StatelessWidget {
  const BalanceChip({super.key, required this.onTopUp});

  final VoidCallback onTopUp;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return ListenableBuilder(
      listenable: context.walletController,
      builder: (BuildContext context, Widget? _) {
        final WalletController wallet = context.walletController;
        final ScreenState<WalletSnapshot> state = wallet.state;
        final bool data = state is ScreenData<WalletSnapshot>;
        final bool failed = state is ScreenError<WalletSnapshot>;
        final bool loading = !data && !failed;
        final String balance = data
            ? context.fmt.integer(wallet.available)
            : '—';
        return Semantics(
          button: true,
          label: data
              ? context.l10n.homeBalanceSemantics(balance)
              : context.l10n.walletUnavailable,
          child: SizedBox(
            height: AppSpacing.minTapTarget,
            child: Center(
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTopUp,
                child: Container(
                  height: 34,
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.sm,
                    end: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: colors.gold),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.monetization_on_outlined,
                        size: 16,
                        color: colors.goldDeep,
                      ),
                      const SizedBox(width: 6),
                      if (loading)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Text(
                          balance,
                          maxLines: 1,
                          style: context.text.labelMedium?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: colors.goldInk,
                          ),
                        ),
                      const SizedBox(width: 6),
                      if (failed)
                        IconButton(
                          onPressed: wallet.refresh,
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: colors.goldDeep,
                          ),
                          tooltip: context.l10n.retry,
                          splashRadius: 18,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          padding: EdgeInsets.zero,
                        )
                      else
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.resumeBg,
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            size: 15,
                            color: colors.cream,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
