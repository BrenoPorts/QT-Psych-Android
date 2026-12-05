package options;

class MobileOptionsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Mobile Options';
		rpcTitle = 'Mobile Options Menu';

		var option:Option = new Option('Invisible Hitbox',
			'If checked, the hitbox lanes stay hidden when you press them.',
			'invisibleHitbox',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Invisible Pause Button',
			'If checked, the pause button in the top right corner is hidden but still works.',
			'invisiblePauseButton',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Dodge Button',
			'Where the dodge button stays on songs with dodging.',
			'dodgeButton',
			'string',
			'Down',
			['Up', 'Down']);
		addOption(option);

		var option:Option = new Option('Unlock All',
			'If checked, every locked song shows up in Freeplay.',
			'unlockAll',
			'bool',
			false);
		addOption(option);

		super();
	}
}
