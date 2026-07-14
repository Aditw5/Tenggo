const { PrismaClient, ReminderStatus } = require('@prisma/client');

const prisma = new PrismaClient();
const dateFormat = new Intl.DateTimeFormat('id-ID', {
  day: '2-digit',
  month: 'long',
  year: 'numeric',
  timeZone: 'UTC',
});
const numberFormat = new Intl.NumberFormat('id-ID');

async function main() {
  const documentReminders = await prisma.reminder.findMany({
    where: { documentId: { not: null }, status: ReminderStatus.PENDING },
    include: { document: true },
  });
  for (const reminder of documentReminders) {
    if (!reminder.document) continue;
    await prisma.reminder.update({
      where: { id: reminder.id },
      data: {
        title: `Masa berlaku ${reminder.document.name} segera habis`,
        body: `Dokumen ${reminder.document.name} berakhir ${dateFormat.format(reminder.dueAt)}. Tersisa ${reminder.daysBefore} hari.`,
      },
    });
  }

  const subscriptions = await prisma.subscription.findMany({
    include: { reminders: true },
  });
  let subscriptionsCreated = 0;
  for (const subscription of subscriptions) {
    if (subscription.status !== 'ACTIVE' || subscription.reminders.length > 0) {
      continue;
    }
    const daysBefore = 3;
    const remindAt = new Date(
      subscription.nextBillingAt.getTime() - daysBefore * 86400000,
    );
    await prisma.reminder.create({
      data: {
        userId: subscription.userId,
        subscriptionId: subscription.id,
        title: `Tagihan ${subscription.serviceName} segera jatuh tempo`,
        body: `Tagihan Rp ${numberFormat.format(Number(subscription.monthlyCost))} jatuh tempo ${dateFormat.format(subscription.nextBillingAt)}. Tersisa ${daysBefore} hari.`,
        remindAt,
        dueAt: subscription.nextBillingAt,
        daysBefore,
      },
    });
    subscriptionsCreated += 1;
  }

  console.log(
    `Updated ${documentReminders.length} document reminders; created ${subscriptionsCreated} subscription reminders.`,
  );
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(() => prisma.$disconnect());
