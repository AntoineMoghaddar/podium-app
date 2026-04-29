class MailMessage {
  final String id;
  final String from;
  final String subject;
  final String body;
  final DateTime date;
  final bool isRead;
  final String? applicantId;

  const MailMessage({
    required this.id,
    required this.from,
    required this.subject,
    required this.body,
    required this.date,
    this.isRead = false,
    this.applicantId,
  });

  bool get isApplicantMail => applicantId != null;

  MailMessage markRead() => MailMessage(
    id: id, from: from, subject: subject, body: body,
    date: date, isRead: true, applicantId: applicantId,
  );
}
