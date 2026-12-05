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

		super();
	}
}
