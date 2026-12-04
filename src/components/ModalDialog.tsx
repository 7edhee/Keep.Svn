import { useEffect, type ReactNode } from 'react';

interface ModalDialogProps {
  open: boolean;
  title: string;
  onClose: () => void;
  children: ReactNode;
  actions?: ReactNode;
}

export function ModalDialog({
  open,
  title,
  onClose,
  children,
  actions,
}: ModalDialogProps) {
  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div
      className="absolute inset-0 z-50 flex items-center justify-center bg-black/25 p-4 backdrop-blur-sm dark:bg-black/65"
      role="dialog"
      aria-modal="true"
      aria-labelledby="modal-dialog-title"
      onClick={onClose}
    >
      <div
        className="smooth-spring w-full max-w-[360px] rounded-[24px] border border-black/10 bg-white p-5 text-[#111111] shadow-[0_24px_48px_rgba(0,0,0,0.14)] transition-transform duration-200 dark:border-white/12 dark:bg-[#1a1c21] dark:text-[#f5f5f7] dark:shadow-[0_24px_48px_rgba(0,0,0,0.55)]"
        onClick={(e) => e.stopPropagation()}
      >
        <h2
          id="modal-dialog-title"
          className="text-base font-semibold tracking-tight text-[#111111] dark:text-white"
        >
          {title}
        </h2>
        <div className="mt-3.5 text-sm text-[#555555] dark:text-white/75">
          {children}
        </div>
        {actions && (
          <div className="mt-5 flex items-center justify-end gap-2">
            {actions}
          </div>
        )}
      </div>
    </div>
  );
}

interface BottomSheetProps {
  open: boolean;
  onClose: () => void;
  children: ReactNode;
}

export function BottomSheet({ open, onClose, children }: BottomSheetProps) {
  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div
      className="absolute inset-0 z-50 flex items-end justify-center bg-black/25 backdrop-blur-sm dark:bg-black/65"
      role="dialog"
      aria-modal="true"
      onClick={onClose}
    >
      <div
        className="smooth-spring w-full rounded-t-[26px] border-t border-black/10 bg-white pb-6 pt-3 text-[#111111] shadow-[0_-16px_40px_rgba(0,0,0,0.1)] transition-transform duration-200 dark:border-white/12 dark:bg-[#1a1c21] dark:text-[#f5f5f7] dark:shadow-[0_-16px_40px_rgba(0,0,0,0.5)]"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="mx-auto mb-3 h-1.5 w-10 rounded-full bg-black/15 dark:bg-white/20" />
        {children}
      </div>
    </div>
  );
}
