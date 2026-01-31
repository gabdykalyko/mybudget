import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from '@/components/ui/popover';
import { CalendarIcon, X } from 'lucide-react';
import { format, startOfMonth, endOfMonth, startOfWeek, endOfWeek, subMonths, startOfYear } from 'date-fns';
import { ru, kk, enUS } from 'date-fns/locale';

interface DateRangeFilterProps {
  onChange: (range: { start_date: string; end_date: string } | null) => void;
}

export function DateRangeFilter({ onChange }: DateRangeFilterProps) {
  const { t, i18n } = useTranslation();
  const [startDate, setStartDate] = useState('');
  const [endDate, setEndDate] = useState('');
  const [isOpen, setIsOpen] = useState(false);

  const getLocale = () => {
    switch (i18n.language) {
      case 'kk': return kk;
      case 'en': return enUS;
      default: return ru;
    }
  };

  const quickRanges = [
    { label: t('dates.today'), getValue: () => {
      const today = format(new Date(), 'yyyy-MM-dd');
      return { start: today, end: today };
    }},
    { label: t('dates.thisWeek'), getValue: () => ({
      start: format(startOfWeek(new Date(), { weekStartsOn: 1 }), 'yyyy-MM-dd'),
      end: format(endOfWeek(new Date(), { weekStartsOn: 1 }), 'yyyy-MM-dd'),
    })},
    { label: t('dates.thisMonth'), getValue: () => ({
      start: format(startOfMonth(new Date()), 'yyyy-MM-dd'),
      end: format(endOfMonth(new Date()), 'yyyy-MM-dd'),
    })},
    { label: t('dates.lastMonth'), getValue: () => {
      const lastMonth = subMonths(new Date(), 1);
      return {
        start: format(startOfMonth(lastMonth), 'yyyy-MM-dd'),
        end: format(endOfMonth(lastMonth), 'yyyy-MM-dd'),
      };
    }},
    { label: t('dates.thisYear'), getValue: () => ({
      start: format(startOfYear(new Date()), 'yyyy-MM-dd'),
      end: format(new Date(), 'yyyy-MM-dd'),
    })},
  ];

  const handleApply = () => {
    if (startDate && endDate) {
      onChange({ start_date: startDate, end_date: endDate });
      setIsOpen(false);
    }
  };

  const handleClear = () => {
    setStartDate('');
    setEndDate('');
    onChange(null);
    setIsOpen(false);
  };

  const handleQuickRange = (range: { start: string; end: string }) => {
    setStartDate(range.start);
    setEndDate(range.end);
    onChange({ start_date: range.start, end_date: range.end });
    setIsOpen(false);
  };

  const getDisplayText = () => {
    if (startDate && endDate) {
      try {
        const start = new Date(startDate);
        const end = new Date(endDate);
        return `${format(start, 'd MMM', { locale: getLocale() })} – ${format(end, 'd MMM yyyy', { locale: getLocale() })}`;
      } catch {
        return t('dates.custom');
      }
    }
    return t('dates.custom');
  };

  const hasSelection = startDate && endDate;

  return (
    <Popover open={isOpen} onOpenChange={setIsOpen}>
      <PopoverTrigger asChild>
        <Button variant="outline" className="min-w-[180px] justify-start gap-2">
          <CalendarIcon className="h-4 w-4" />
          <span className={hasSelection ? '' : 'text-muted-foreground'}>
            {getDisplayText()}
          </span>
          {hasSelection && (
            <X
              className="h-4 w-4 ml-auto opacity-50 hover:opacity-100"
              onClick={(e) => {
                e.stopPropagation();
                handleClear();
              }}
            />
          )}
        </Button>
      </PopoverTrigger>
      <PopoverContent className="w-auto p-4" align="start">
        <div className="space-y-4">
          {/* Quick ranges */}
          <div className="flex flex-wrap gap-2">
            {quickRanges.map((range) => (
              <Button
                key={range.label}
                variant="outline"
                size="sm"
                onClick={() => handleQuickRange(range.getValue())}
              >
                {range.label}
              </Button>
            ))}
          </div>

          <div className="border-t pt-4" />

          {/* Date inputs */}
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <Label htmlFor="start-date">{t('dates.from')}</Label>
              <Input
                id="start-date"
                type="date"
                value={startDate}
                onChange={(e) => setStartDate(e.target.value)}
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="end-date">{t('dates.to')}</Label>
              <Input
                id="end-date"
                type="date"
                value={endDate}
                onChange={(e) => setEndDate(e.target.value)}
                min={startDate}
              />
            </div>
          </div>

          {/* Actions */}
          <div className="flex gap-2 pt-2">
            <Button variant="outline" onClick={handleClear} className="flex-1">
              {t('common.cancel')}
            </Button>
            <Button onClick={handleApply} className="flex-1" disabled={!startDate || !endDate}>
              {t('common.save')}
            </Button>
          </div>
        </div>
      </PopoverContent>
    </Popover>
  );
}
