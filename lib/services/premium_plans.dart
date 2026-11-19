/// Premium plans used for Razorpay checkout + entitlement updates.
class PremiumPlan {
  final String id;
  final String title;
  final String subtitle;
  final int amountPaise;
  final int? durationDays;

  const PremiumPlan({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amountPaise,
    required this.durationDays,
  });
}

class PremiumPlans {
  static const PremiumPlan oneExam = PremiumPlan(
    id: 'unlock_1_exam_month',
    title: 'Premium Monthly',
    subtitle: '₹49 / 1 month (all exams + ads free)',
    amountPaise: 4900,
    durationDays: 30,
  );

  static const PremiumPlan twoExamsMonth = PremiumPlan(
    id: 'unlock_2_exams_month',
    title: 'Premium Quarterly',
    subtitle: '₹79 / 3 months (all exams + ads free)',
    amountPaise: 7900,
    durationDays: 90,
  );

  static const PremiumPlan allYear = PremiumPlan(
    id: 'year_all',
    title: 'Premium Yearly',
    subtitle: '₹229 / year (all exams + ads free)',
    amountPaise: 22900,
    durationDays: 365,
  );

  static const List<PremiumPlan> all = [oneExam, twoExamsMonth, allYear];
}

extension PremiumPlansLookup on PremiumPlans {
  static PremiumPlan? byId(String id) {
    for (final p in PremiumPlans.all) {
      if (p.id == id) return p;
    }
    return null;
  }
}
