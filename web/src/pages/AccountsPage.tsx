import { useState, useEffect } from 'react';
import { Plus, Wallet, CreditCard, PiggyBank, TrendingUp, MoreVertical, Pencil, Trash2 } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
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
import type { Account } from '@/types';
import { formatCurrency } from '@/lib/format';

const ACCOUNT_TYPES = [
  { value: 'cash', label: 'Наличные', icon: Wallet },
  { value: 'card', label: 'Карта', icon: CreditCard },
  { value: 'savings', label: 'Накопления', icon: PiggyBank },
  { value: 'investment', label: 'Инвестиции', icon: TrendingUp },
];

const COLORS = [
  '#ef4444', '#f97316', '#eab308', '#22c55e', '#14b8a6',
  '#0ea5e9', '#6366f1', '#8b5cf6', '#ec4899', '#6b7280',
];

const getAccountIcon = (type: string) => {
  const found = ACCOUNT_TYPES.find((t) => t.value === type);
  return found?.icon || Wallet;
};

const getAccountTypeLabel = (type: string) => {
  const found = ACCOUNT_TYPES.find((t) => t.value === type);
  return found?.label || type;
};

export function AccountsPage() {
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [loading, setLoading] = useState(true);
  const [isDialogOpen, setIsDialogOpen] = useState(false);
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
      toast.error('Не удалось загрузить счета');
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
      toast.error('Введите название счёта');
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
        toast.success('Счёт обновлён');
      } else {
        await accountsApi.create({
          name: form.name,
          account_type: form.account_type,
          balance: parseFloat(form.balance) || 0,
          color: form.color,
        });
        toast.success('Счёт создан');
      }
      setIsDialogOpen(false);
      fetchAccounts();
    } catch (error: any) {
      console.error('Failed to save account:', error);
      const errorMessage =
        error.response?.data?.errors?.join(', ') || 'Не удалось сохранить счёт';
      toast.error(errorMessage);
    }
  };

  const handleDelete = async (id: number) => {
    if (!window.confirm('Удалить этот счёт?')) return;

    try {
      await accountsApi.remove(id);
      toast.success('Счёт удалён');
      fetchAccounts();
    } catch (error) {
      console.error('Failed to delete account:', error);
      toast.error('Не удалось удалить счёт');
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold text-foreground">Счета</h1>
        <Button onClick={openCreateDialog} size="sm">
          <Plus className="h-4 w-4 mr-2" />
          Добавить
        </Button>
      </div>

      {/* Total Balance */}
      <Card className="bg-gradient-to-br from-indigo-500 to-purple-600 text-white">
        <CardContent className="pt-6">
          <p className="text-indigo-100 text-sm">Общий баланс</p>
          <p className="text-3xl font-bold mt-1">{formatCurrency(totalBalance)}</p>
          <p className="text-indigo-200 text-sm mt-2">{accounts.length} счетов</p>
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
              <p className="text-gray-500">Нет счетов</p>
              <p className="text-gray-400 text-sm mt-1">
                Добавьте первый счёт для отслеживания финансов
              </p>
              <Button onClick={openCreateDialog} className="mt-4">
                <Plus className="h-4 w-4 mr-2" />
                Добавить счёт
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
                          {getAccountTypeLabel(account.account_type)}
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
                            Редактировать
                          </DropdownMenuItem>
                          <DropdownMenuItem
                            onClick={() => handleDelete(account.id)}
                            className="text-red-600"
                          >
                            <Trash2 className="h-4 w-4 mr-2" />
                            Удалить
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
              {editingAccount ? 'Редактировать счёт' : 'Новый счёт'}
            </DialogTitle>
            <DialogDescription>
              {editingAccount
                ? 'Измените данные счёта'
                : 'Добавьте новый счёт для отслеживания финансов'}
            </DialogDescription>
          </DialogHeader>
          <form onSubmit={handleSubmit} className="space-y-4 pt-4">
            <div className="space-y-2">
              <Label htmlFor="name">Название</Label>
              <Input
                id="name"
                placeholder="Например, Kaspi Gold"
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                required
              />
            </div>

            <div className="space-y-2">
              <Label htmlFor="type">Тип счёта</Label>
              <Select
                value={form.account_type}
                onValueChange={(value) => setForm({ ...form, account_type: value })}
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  {ACCOUNT_TYPES.map((type) => (
                    <SelectItem key={type.value} value={type.value}>
                      <div className="flex items-center gap-2">
                        <type.icon className="h-4 w-4" />
                        {type.label}
                      </div>
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>

            <div className="space-y-2">
              <Label htmlFor="balance">Начальный баланс</Label>
              <Input
                id="balance"
                type="number"
                placeholder="0"
                value={form.balance}
                onChange={(e) => setForm({ ...form, balance: e.target.value })}
              />
            </div>

            <div className="space-y-2">
              <Label>Цвет</Label>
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
              {editingAccount ? 'Сохранить' : 'Создать'}
            </Button>
          </form>
        </DialogContent>
      </Dialog>
    </div>
  );
}

