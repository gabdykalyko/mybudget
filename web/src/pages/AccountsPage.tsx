import axios from 'axios';
import { useState, useEffect } from 'react';
import { useTranslation } from 'react-i18next';
import { Plus, Wallet, CreditCard, PiggyBank, TrendingUp, MoreVertical, Pencil, Trash2, ArrowRightLeft } from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogDescription,
} from '@/components/ui/dialog';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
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
import { accountsApi } from '@/api/accounts';
import { TransferDialog } from '@/components/TransferDialog';
import type { Account } from '@/types';
import { formatCurrency } from '@/lib/format';

const COLORS = [
  '#ef4444', '#f97316', '#eab308', '#22c55e', '#14b8a6',
  '#0ea5e9', '#6366f1', '#8b5cf6', '#ec4899', '#6b7280',
];

const ACCOUNT_TYPE_ICONS: Record<string, typeof Wallet> = {
  cash: Wallet,
  card: CreditCard,
  savings: PiggyBank,
  investment: TrendingUp,
};

const getAccountIcon = (type: string) => {
  return ACCOUNT_TYPE_ICONS[type] || Wallet;
};

export function AccountsPage() {
  const { t } = useTranslation();
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [loading, setLoading] = useState(true);
  const [isDialogOpen, setIsDialogOpen] = useState(false);
  const [isTransferDialogOpen, setIsTransferDialogOpen] = useState(false);
  const [editingAccount, setEditingAccount] = useState<Account | null>(null);
  const [form, setForm] = useState({
    name: '',
    account_type: 'card',
    balance: '',
    color: '#6366f1',
  });

  const fetchAccounts = async () => {
    try {
      const data = await accountsApi.getAll();
      setAccounts(data);
    } catch (error) {
      console.error('Failed to fetch accounts:', error);
      toast.error(t('errors.generic'));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchAccounts();
  }, []);

  const totalBalance = accounts.reduce((sum, acc) => sum + acc.balance, 0);

  const openCreateDialog = () => {
    setEditingAccount(null);
    setForm({
      name: '',
      account_type: 'card',
      balance: '',
      color: '#6366f1',
    });
    setIsDialogOpen(true);
  };

  const openEditDialog = (account: Account) => {
    setEditingAccount(account);
    setForm({
      name: account.name,
      account_type: account.account_type,
      balance: account.balance.toString(),
      color: account.color,
    });
    setIsDialogOpen(true);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.name.trim()) {
      toast.error(t('errors.required'));
      return;
    }

    try {
      if (editingAccount) {
        await accountsApi.update(editingAccount.id, {
          name: form.name,
          account_type: form.account_type,
          balance: parseFloat(form.balance) || 0,
          color: form.color,
        });
        toast.success(t('common.save'));
      } else {
        await accountsApi.create({
          name: form.name,
          account_type: form.account_type,
          balance: parseFloat(form.balance) || 0,
          color: form.color,
        });
        toast.success(t('common.create'));
      }
      setIsDialogOpen(false);
      fetchAccounts();
    } catch (error) {
      console.error('Failed to save account:', error);
      const errorMessage =
        (axios.isAxiosError(error) && error.response?.data?.errors?.join(', ')) || t('errors.generic');
      toast.error(errorMessage);
    }
  };

  const handleDelete = async (id: number) => {
    if (!window.confirm(t('accounts.deleteConfirm'))) return;

    try {
      await accountsApi.remove(id);
      toast.success(t('common.delete'));
      fetchAccounts();
    } catch (error) {
      console.error('Failed to delete account:', error);
      toast.error(t('errors.generic'));
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold text-foreground">{t('accounts.title')}</h1>
        <div className="flex items-center gap-2">
          <Button
            onClick={() => setIsTransferDialogOpen(true)}
            size="sm"
            variant="outline"
            disabled={accounts.length < 2}
          >
            <ArrowRightLeft className="h-4 w-4 mr-2" />
            {t('accounts.transfer')}
          </Button>
          <Button onClick={openCreateDialog} size="sm">
            <Plus className="h-4 w-4 mr-2" />
            {t('common.add')}
          </Button>
        </div>
      </div>

      {/* Total Balance */}
      <Card className="bg-gradient-to-br from-indigo-500 to-purple-600 text-white">
        <CardContent className="pt-6">
          <p className="text-indigo-100 text-sm">{t('accounts.totalBalance')}</p>
          <p className="text-3xl font-bold mt-1">{formatCurrency(totalBalance)}</p>
          <p className="text-indigo-200 text-sm mt-2">{accounts.length} {t('accounts.title').toLowerCase()}</p>
        </CardContent>
      </Card>

      {/* Accounts List */}
      <div className="space-y-3">
        {loading ? (
          <div className="flex items-center justify-center py-8">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
          </div>
        ) : accounts.length === 0 ? (
          <Card>
            <CardContent className="py-8 text-center">
              <Wallet className="h-12 w-12 mx-auto text-gray-400 mb-4" />
              <p className="text-gray-500">{t('accounts.noAccounts')}</p>
              <p className="text-gray-400 text-sm mt-1">
                {t('accounts.addFirst')}
              </p>
              <Button onClick={openCreateDialog} className="mt-4">
                <Plus className="h-4 w-4 mr-2" />
                {t('accounts.newAccount')}
              </Button>
            </CardContent>
          </Card>
        ) : (
          accounts.map((account) => {
            const Icon = getAccountIcon(account.account_type);
            return (
              <Card key={account.id} className="hover:shadow-md transition-shadow">
                <CardContent className="py-4">
                  <div className="flex items-center justify-between">
                    <div className="flex items-center gap-4">
                      <div
                        className="w-12 h-12 rounded-full flex items-center justify-center"
                        style={{ backgroundColor: account.color + '20' }}
                      >
                        <Icon className="h-6 w-6" style={{ color: account.color }} />
                      </div>
                      <div>
                        <p className="font-semibold text-foreground">{account.name}</p>
                        <p className="text-sm text-muted-foreground">
                          {t(`accounts.types.${account.account_type}`)}
                        </p>
                      </div>
                    </div>
                    <div className="flex items-center gap-4">
                      <p
                        className={`font-bold text-lg ${
                          account.balance >= 0 ? 'text-green-600' : 'text-red-600'
                        }`}
                      >
                        {formatCurrency(account.balance)}
                      </p>
                      <DropdownMenu>
                        <DropdownMenuTrigger asChild>
                          <Button variant="ghost" size="icon">
                            <MoreVertical className="h-4 w-4" />
                          </Button>
                        </DropdownMenuTrigger>
                        <DropdownMenuContent align="end">
                          <DropdownMenuItem onClick={() => openEditDialog(account)}>
                            <Pencil className="h-4 w-4 mr-2" />
                            {t('common.edit')}
                          </DropdownMenuItem>
                          <DropdownMenuItem
                            onClick={() => handleDelete(account.id)}
                            className="text-red-600"
                          >
                            <Trash2 className="h-4 w-4 mr-2" />
                            {t('common.delete')}
                          </DropdownMenuItem>
                        </DropdownMenuContent>
                      </DropdownMenu>
                    </div>
                  </div>
                </CardContent>
              </Card>
            );
          })
        )}
      </div>

      {/* Create/Edit Dialog */}
      <Dialog open={isDialogOpen} onOpenChange={setIsDialogOpen}>
        <DialogContent className="sm:max-w-[425px]">
          <DialogHeader>
            <DialogTitle>
              {editingAccount ? t('accounts.editAccount') : t('accounts.newAccount')}
            </DialogTitle>
            <DialogDescription>
              {editingAccount
                ? t('accounts.editAccount')
                : t('accounts.addFirst')}
            </DialogDescription>
          </DialogHeader>
          <form onSubmit={handleSubmit} className="space-y-4 pt-4">
            <div className="space-y-2">
              <Label htmlFor="name">{t('accounts.name')}</Label>
              <Input
                id="name"
                placeholder={t('accounts.name')}
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
            </div>

            <div className="space-y-2">
              <Label htmlFor="type">{t('accounts.type')}</Label>
              <Select
                value={form.account_type}
                onValueChange={(value) => setForm({ ...form, account_type: value })}
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  {(['cash', 'card', 'savings', 'investment'] as const).map((type) => {
                    const Icon = ACCOUNT_TYPE_ICONS[type];
                    return (
                      <SelectItem key={type} value={type}>
                        <div className="flex items-center gap-2">
                          <Icon className="h-4 w-4" />
                          {t(`accounts.types.${type}`)}
                        </div>
                      </SelectItem>
                    );
                  })}
                </SelectContent>
              </Select>
            </div>

            <div className="space-y-2">
              <Label htmlFor="balance">{t('accounts.initialBalance')}</Label>
              <Input
                id="balance"
                type="number"
                placeholder="0"
                value={form.balance}
                onChange={(e) => setForm({ ...form, balance: e.target.value })}
              />
            </div>

            <div className="space-y-2">
              <Label>{t('accounts.color')}</Label>
              <div className="flex gap-2 flex-wrap">
                {COLORS.map((color) => (
                  <button
                    key={color}
                    type="button"
                    className={`w-8 h-8 rounded-full transition-transform ${
                      form.color === color ? 'ring-2 ring-offset-2 ring-indigo-500 scale-110' : ''
                    }`}
                    style={{ backgroundColor: color }}
                    onClick={() => setForm({ ...form, color })}
                  />
                ))}
              </div>
            </div>

            <Button type="submit" className="w-full">
              {editingAccount ? t('common.save') : t('common.create')}
            </Button>
          </form>
        </DialogContent>
      </Dialog>

      {/* Transfer Dialog */}
      <TransferDialog
        open={isTransferDialogOpen}
        onOpenChange={setIsTransferDialogOpen}
        accounts={accounts}
        onSuccess={fetchAccounts}
      />
    </div>
  );
}

