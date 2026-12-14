import axios from 'axios';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { ArrowRightLeft } from 'lucide-react';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogDescription,
} from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Input } from '@/components/ui/input';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { toast } from 'sonner';
import { transfersApi } from '@/api/transfers';
import type { Account } from '@/types';
import { formatCurrency } from '@/lib/format';

interface TransferDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  accounts: Account[];
  onSuccess: () => void;
}

export function TransferDialog({
  open,
  onOpenChange,
  accounts,
  onSuccess,
}: TransferDialogProps) {
  const { t } = useTranslation();
  const [loading, setLoading] = useState(false);
  const [form, setForm] = useState({
    from_account_id: '',
    to_account_id: '',
    amount: '',
    description: '',
    transfer_date: new Date().toISOString().split('T')[0],
  });

  const selectedFromAccount = accounts.find(
    (a) => a.id === parseInt(form.from_account_id)
  );

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    if (!form.from_account_id) {
      toast.error(t('transfer.selectAccount'));
      return;
    }

    if (!form.to_account_id) {
      toast.error(t('transfer.selectAccount'));
      return;
    }

    if (form.from_account_id === form.to_account_id) {
      toast.error(t('transfer.sameAccountError'));
      return;
    }

    const amount = parseFloat(form.amount);
    if (!amount || amount <= 0) {
      toast.error(t('transfer.invalidAmount'));
      return;
    }

    if (selectedFromAccount && amount > selectedFromAccount.balance) {
      toast.error(t('transfer.insufficientFunds'));
      return;
    }

    setLoading(true);
    try {
      await transfersApi.create({
        from_account_id: parseInt(form.from_account_id),
        to_account_id: parseInt(form.to_account_id),
        amount,
        currency: 'KZT',
        description: form.description || undefined,
        transfer_date: form.transfer_date,
      });
      toast.success(t('transfer.success'));
      onOpenChange(false);
      setForm({
        from_account_id: '',
        to_account_id: '',
        amount: '',
        description: '',
        transfer_date: new Date().toISOString().split('T')[0],
      });
      onSuccess();
    } catch (error) {
      console.error('Failed to create transfer:', error);
      const errorMessage =
        (axios.isAxiosError(error) && error.response?.data?.errors?.join(', ')) || t('transfer.error');
      toast.error(errorMessage);
    } finally {
      setLoading(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-[425px]">
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2">
            <ArrowRightLeft className="h-5 w-5" />
            {t('transfer.title')}
          </DialogTitle>
          <DialogDescription>
            {t('transfer.subtitle')}
          </DialogDescription>
        </DialogHeader>
        <form onSubmit={handleSubmit} className="space-y-4 pt-4">
          <div className="space-y-2">
            <Label htmlFor="from_account">{t('transfer.fromAccount')}</Label>
            <Select
              value={form.from_account_id}
              onValueChange={(value) =>
                setForm({ ...form, from_account_id: value })
              }
            >
              <SelectTrigger>
                <SelectValue placeholder={t('transfer.selectAccount')} />
              </SelectTrigger>
              <SelectContent>
                {accounts.map((account) => (
                  <SelectItem key={account.id} value={account.id.toString()}>
                    <div className="flex items-center justify-between gap-4 w-full">
                      <span>{account.name}</span>
                      <span className="text-muted-foreground text-sm">
                        {formatCurrency(account.balance)}
                      </span>
                    </div>
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            {selectedFromAccount && (
              <p className="text-sm text-muted-foreground">
                {t('transfer.available')}: {formatCurrency(selectedFromAccount.balance)}
              </p>
            )}
          </div>

          <div className="space-y-2">
            <Label htmlFor="to_account">{t('transfer.toAccount')}</Label>
            <Select
              value={form.to_account_id}
              onValueChange={(value) =>
                setForm({ ...form, to_account_id: value })
              }
            >
              <SelectTrigger>
                <SelectValue placeholder={t('transfer.selectAccount')} />
              </SelectTrigger>
              <SelectContent>
                {accounts
                  .filter((a) => a.id.toString() !== form.from_account_id)
                  .map((account) => (
                    <SelectItem key={account.id} value={account.id.toString()}>
                      <div className="flex items-center justify-between gap-4 w-full">
                        <span>{account.name}</span>
                        <span className="text-muted-foreground text-sm">
                          {formatCurrency(account.balance)}
                        </span>
                      </div>
                    </SelectItem>
                  ))}
              </SelectContent>
            </Select>
          </div>

          <div className="space-y-2">
            <Label htmlFor="amount">{t('transfer.amount')}</Label>
            <Input
              id="amount"
              type="number"
              placeholder="0"
              min="0"
              step="0.01"
              value={form.amount}
              onChange={(e) => setForm({ ...form, amount: e.target.value })}
              required
            />
          </div>

          <div className="space-y-2">
            <Label htmlFor="description">{t('transfer.description')}</Label>
            <Input
              id="description"
              placeholder={t('transfer.descriptionPlaceholder')}
              value={form.description}
              onChange={(e) => setForm({ ...form, description: e.target.value })}
            />
          </div>

          <div className="space-y-2">
            <Label htmlFor="transfer_date">{t('transfer.date')}</Label>
            <Input
              id="transfer_date"
              type="date"
              value={form.transfer_date}
              onChange={(e) =>
                setForm({ ...form, transfer_date: e.target.value })
              }
              required
            />
          </div>

          <Button type="submit" className="w-full" disabled={loading}>
            {loading ? t('transfer.submitting') : t('transfer.submit')}
          </Button>
        </form>
      </DialogContent>
    </Dialog>
  );
}
