--!strict
-- Which full panels are open (the shop, the summary, the boon draft). While any
-- is, AimController lets go of the mouse so the knight can click.

local Modal = {}

local open: { [string]: boolean } = {}

function Modal.set(name: string, isOpen: boolean)
	open[name] = if isOpen then true else nil
end

function Modal.isOpen(name: string): boolean
	return open[name] == true
end

function Modal.any(): boolean
	return next(open) ~= nil
end

return Modal
